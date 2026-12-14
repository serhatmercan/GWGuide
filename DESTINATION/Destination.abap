*&---------------------------------------------------------------------
*& RFC destination resolution in a Gateway DPC
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& STATEMENT FRAGMENTS for use inside a DPC_EXT method. Three alternatives,
*& each opened by an "*& Example N" banner; only one is live. Example 2 is
*& the one to use in productive code (GW Rule 10.1).
*&
*& THE THREE CONCEPTS - keep them apart
*&
*&   System alias        Gateway configuration. Maintained per service in
*&                       /IWFND/MAINT_SERVICE. Says WHICH backend this
*&                       service talks to in THIS system. Transportable,
*&                       maintainable by Basis, no code change needed.
*&
*&   RFC destination     SM59 object the alias points at. Holds host,
*&                       client, and the authentication method (trusted
*&                       RFC, technical user, ...).
*&
*&   Local execution     Embedded deployment: the hub and the backend are
*&                       the same system. The alias resolves to
*&                       initial/'NONE' and the function module must be
*&                       called WITHOUT a DESTINATION.
*&
*&   Remote execution    Hub deployment: hub and backend are separate
*&                       systems. CALL FUNCTION ... DESTINATION.
*&
*& TRANSACTION CONSEQUENCE - easy to miss
*& A remote CALL FUNCTION ... DESTINATION runs in its OWN LUW on the
*& target system. The framework's commit of the request does not reach
*& it: close a remote BAPI with BAPI_TRANSACTION_COMMIT on the same
*& destination, in a standalone request only (GW Rule 6.4). A local call
*& shares the request's LUW, and the framework commits it (GW Rules 6.1,
*& 6.3). The same DPC code path therefore needs a DIFFERENT strategy
*& depending on which branch it took. See the root README, "Transaction
*& Handling (SAP LUW)".
*&
*& SECURITY
*& A trusted ("TRUSTING@...") destination PROPAGATES THE CALLER'S IDENTITY
*& without re-authentication. It does NOT propagate authorization: the
*& called function module is still responsible for checking whether that
*& user may perform the business action. Where a destination uses a
*& TECHNICAL user instead, the caller's identity is lost entirely and all
*& business authorization must happen before the call.
*&
*& All system IDs and destination names below are neutral placeholders.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              activated after two fixes, carrier
*&              zcl_zsm_dpc_destination (Examples 1-3 in a
*&              xxxset_get_entity redefinition; stand-ins selection,
*&              headers)
*&---------------------------------------------------------------------

*&---------------------------------------------------------------------
*& Example 1 - read the configured alias straight from the Gateway tables
*&---------------------------------------------------------------------
" DIAGNOSTIC USE ONLY. Useful for understanding how /IWFND/MAINT_SERVICE
" stores its configuration, or for a one-off analysis report.
"
" Do NOT use this in productive code:
"   - /IWFND/C_MGDEAM, /IWFND/I_MED_SRH and /IWFND/C_DFSYAL are framework
"     -internal tables/views, not a released API; their structure can
"     change between SAP_GWFND releases and support packages
"   - it bypasses the framework's own determination and caching
"   - hard-coding service_version breaks silently once the service is
"     versioned
" Use Example 2 instead.
"
" NOT A RELEASED API - verify in your system.
SELECT SINGLE mgdeam~system_alias, dfsyal~rfc_dest
  FROM /iwfnd/c_mgdeam AS mgdeam
  INNER JOIN /iwfnd/i_med_srh AS med_srh ON med_srh~srv_identifier EQ mgdeam~service_id
  INNER JOIN /iwfnd/c_dfsyal  AS dfsyal  ON dfsyal~system_alias    EQ mgdeam~system_alias
  WHERE med_srh~service_name    EQ 'TASKPROCESSING'   " standard SAP service, example only
    AND med_srh~service_version EQ '1'
    " The default flag belongs to the service-alias assignment
    " (/IWFND/C_MGDEAM); /IWFND/C_DFSYAL has no IS_DEFAULT column.
    AND mgdeam~is_default       EQ @abap_true
  INTO @DATA(system_alias_entry).

*&---------------------------------------------------------------------
*& Example 2 - resolve from the service configuration (use this one)
*&---------------------------------------------------------------------
" Asks the framework which destination THIS service is configured with,
" through the data-provider facade. Release-safe, transport-friendly, and
" it handles embedded and hub deployment from one code path.
" ---------------------------------------------------------------------
" MESSAGE in EXCEPTIONS needs a character-like field (c, n, d, t);
" a string is rejected by the syntax check.
DATA error_text  TYPE bapi_msg.
DATA return_code TYPE sy-subrc.

CONSTANTS function_module TYPE tfdir-funcname VALUE 'ZSM_FM_READ_HEADERS'.

DATA(data_provider_facade) = /iwbep/if_mgw_conv_srv_runtime~get_dp_facade( ).
DATA(rfc_destination)      = /iwbep/cl_sb_gen_dpc_rt_util=>get_rfc_destination( io_dp_facade = data_provider_facade ).

IF rfc_destination IS INITIAL OR rfc_destination = 'NONE'.

  " EMBEDDED deployment - hub and backend are the same system.
  " Call locally; the call shares this LUW.
  TRY.
      CALL FUNCTION function_module
        EXPORTING selection = selection
        IMPORTING headers   = headers.

      return_code = sy-subrc.

    CATCH cx_root INTO DATA(unexpected_error).
      " The text is kept for the log below, never for the response
      " (GW Rule 5.5).
      return_code = 1001.
      error_text  = unexpected_error->get_text( ).
  ENDTRY.

ELSE.

  " HUB deployment - separate backend. The call runs in its OWN LUW there.
  " system_failure / communication_failure are RFC-layer exceptions and
  " only apply to a call WITH a DESTINATION. MESSAGE captures the RFC error
  " text.
  CALL FUNCTION function_module
    DESTINATION rfc_destination
    EXPORTING  selection             = selection
    IMPORTING  headers               = headers
    EXCEPTIONS system_failure        = 1000 MESSAGE error_text
               communication_failure = 1001 MESSAGE error_text
               OTHERS                = 1002.

  return_code = sy-subrc.

ENDIF.

" Act on the captured state - capturing it and then ignoring it is only
" half the pattern. A communication failure is TECHNICAL, not a business
" rejection, and the raw text must not reach the client.
IF return_code <> 0.
  DATA(messages) = mo_context->get_message_container( ).

  " <-- WRITE error_text TO THE APPLICATION LOG HERE.
  "     GW Rule 5.5, ABAPGuide Rule 8.8; ABAPGuide
  "     18-Debugging/README.md, "Application Log (BAL)".
  " zsm_msg 009: The backend system could not be reached. Please contact support.
  messages->add_message( iv_msg_type   = 'E'
                         iv_msg_id     = 'ZSM_MSG'
                         iv_msg_number = '009' ).

  RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                          message_container = messages ).
ENDIF.

*&---------------------------------------------------------------------
*& Example 3 - resolve from sy-sysid
*&---------------------------------------------------------------------
" LAST RESORT. Shown because it is common in the field, and because its
" drawbacks are worth understanding:
"
"   - it duplicates in ABAP what the system alias already expresses as
"     configuration, so every new system (sandbox, second QA, project
"     landscape) needs a code change and a transport
"   - an unknown system must NEVER fall through to production. The ELSE
"     branch below raises instead of guessing.
"
" Prefer Example 2. Use this only where no system alias is maintained for
" the service and the mapping genuinely has to live in code.
"
" DEV / QAS / PRD and EXAMPLE_RFC_* are neutral placeholders - replace them
" with your own landscape's values.
" ---------------------------------------------------------------------
DATA(mapped_destination) = SWITCH rfcdest( sy-sysid
                                           WHEN 'DEV' THEN 'EXAMPLE_RFC_DEV'
                                           WHEN 'QAS' THEN 'EXAMPLE_RFC_QAS'
                                           WHEN 'PRD' THEN 'EXAMPLE_RFC_PRD'
                                           ELSE            'NONE' ).

IF mapped_destination = 'NONE'.
  " Fail loudly rather than silently routing an unrecognised system
  " somewhere it does not belong.
  DATA(unknown_system_messages) = mo_context->get_message_container( ).

  " zsm_msg 011: No RFC destination is configured for system &1
  unknown_system_messages->add_message( iv_msg_type   = 'E'
                                        iv_msg_id     = 'ZSM_MSG'
                                        iv_msg_number = '011'
                                        iv_msg_v1     = CONV #( sy-sysid ) ).

  RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception( message_container = unknown_system_messages ).
ENDIF.

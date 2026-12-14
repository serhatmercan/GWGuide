*&---------------------------------------------------------------------
*& UPDATE_ENTITY - PUT / MERGE on a single entity
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& This file contains INDEPENDENT reference method bodies. They are NOT
*& meant to be pasted together into one DPC_EXT class. Types and function
*& module names are placeholders for your own generated artefacts.
*&
*& AUTHORIZATION BOUNDARY
*& Gateway authenticates the caller and checks service access; it does not
*& authorize the business operation. Production code must enforce the
*& application's own authorization before writing - here, or verifiably
*& inside the called function module. No authorization object is invented
*& in this repository.
*&
*& TRANSACTION (SAP LUW)
*& The framework commits the request's local LUW (GW Rules 6.1, 6.3), so a
*& local call needs no commit. A function module called WITH a destination
*& runs in its own LUW on the target system and is committed on that
*& destination - in a standalone request only, after the E/A/X check (GW
*& Rules 5.4, 6.4). Example 2 therefore commits, or rolls back after a
*& failure, on the remote branch only. See the root README, "Transaction
*& Handling (SAP LUW)".
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14
*&   Example 1  activated, carrier zcl_zsm_dpc_7b_b
*&   Example 2  activated, carrier zcl_zsm_dpc_7b_a
*&---------------------------------------------------------------------

*&---------------------------------------------------------------------
*& Example 1 - skeleton: read the payload and return messages
*&---------------------------------------------------------------------
  " It performs NO write. Add your own persistence before using it; the
  " method still issues no commit (GW Rule 6.1).
  METHOD xxxset_update_entity.

    DATA entity        LIKE er_entity.    " er_entity is a STRUCTURE here
    DATA bapi_messages TYPE bapiret2_t.

    DATA(messages) = mo_context->get_message_container( ).

    " Read the request payload.
    TRY.
        io_data_provider->read_entry_data( IMPORTING es_data = entity ).
      CATCH /iwbep/cx_mgw_tech_exception.
        " A malformed payload is a client error. The framework's exception
        " is not passed as previous: its text would reach the error
        " details of the response (GW Rule 5.5).
        " zsm_msg 003: Request payload could not be read
        messages->add_message( iv_msg_type   = 'E'
                               iv_msg_id     = 'ZSM_MSG'
                               iv_msg_number = '003' ).

        RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                                message_container = messages
                                http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDTRY.

    " Keys arrive separately from the payload and carry the conversion exit
    " already applied when read through get_converted_keys( ).
    DATA keys TYPE zcl_zsm_mpc=>ts_header.
    io_tech_request_context->get_converted_keys( IMPORTING es_key_values = keys ).

    " <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.

    " <-- perform the actual update here, then check E / A / X as in
    "     example 2. Nothing is written in this skeleton.

    " Echo the updated entity back to the client.
    er_entity = entity.

    " Success/info messages reach a Fiori client through the sap-message
    " response header. Use a message class in productive code so the text
    " is translatable - a hard-coded literal is not.
    " zsm_msg 014: The entry was updated
    APPEND VALUE #( type = 'S' id = 'ZSM_MSG' number = '014' ) TO bapi_messages.

    messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                      iv_add_to_response_header = abap_true ).

  ENDMETHOD.


*&---------------------------------------------------------------------
*& Example 2 - update through a remote-enabled function module
*&---------------------------------------------------------------------
  " Shows the local-vs-remote branch. Only the remote branch may commit,
  " on its destination (GW Rule 6.4).
  METHOD xxxset_update_entity.

    CONSTANTS function_module TYPE tfdir-funcname VALUE 'ZSM_FM_UPDATE_HEADER'.

    DATA entity        TYPE zcl_zsm_mpc=>ts_header.
    DATA keys          TYPE zcl_zsm_mpc=>ts_header.
    DATA bapi_messages TYPE bapiret2_t.
    " MESSAGE in EXCEPTIONS needs a character-like field (c, n, d, t);
    " a string is rejected by the syntax check.
    DATA error_text    TYPE bapi_msg.
    DATA return_code   TYPE sy-subrc.

    DATA(messages) = mo_context->get_message_container( ).

    " 1) Payload and keys.
    TRY.
        io_data_provider->read_entry_data( IMPORTING es_data = entity ).
      CATCH /iwbep/cx_mgw_tech_exception.
        " A malformed payload is a client error. The framework's exception
        " is not passed as previous: its text would reach the error
        " details of the response (GW Rule 5.5).
        " zsm_msg 003: Request payload could not be read
        messages->add_message( iv_msg_type   = 'E'
                               iv_msg_id     = 'ZSM_MSG'
                               iv_msg_number = '003' ).

        RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                                message_container = messages
                                http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDTRY.

    io_tech_request_context->get_converted_keys( IMPORTING es_key_values = keys ).

    " ---------------------------------------------------------------
    " 2) Resolve the destination from the SERVICE CONFIGURATION
    "    (system alias in /IWFND/MAINT_SERVICE) rather than from a
    "    hard-coded sy-sysid map. See DESTINATION/Destination.abap for
    "    why that matters.
    "    An initial/NONE destination means embedded deployment: hub and
    "    backend are the same system, so call locally.
    "    VERSION-DEPENDENT: destination lookup.
    "    NOT A RELEASED API - verify in your system.
    "    /IWBEP/CL_SB_GEN_DPC_RT_UTIL (GW Rule 10.1).
    " ---------------------------------------------------------------
    DATA(data_provider_facade) = /iwbep/if_mgw_conv_srv_runtime~get_dp_facade( ).
    DATA(rfc_destination)      = /iwbep/cl_sb_gen_dpc_rt_util=>get_rfc_destination( io_dp_facade = data_provider_facade ).

    " <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    "     For a remote call: before the call, in this system (GW Rule
    "     10.2).
    IF rfc_destination IS INITIAL OR rfc_destination = 'NONE'.
      " Local call - shares the caller's LUW.
      TRY.
          CALL FUNCTION function_module
            EXPORTING header        = entity
            TABLES    bapi_messages = bapi_messages.

          return_code = sy-subrc.
        CATCH cx_root INTO DATA(unexpected_error).
          " The text is kept for the log in step 3, never for the
          " response (GW Rule 5.5).
          return_code = 1001.
          error_text  = unexpected_error->get_text( ).
      ENDTRY.
    ELSE.
      " Remote call - runs in its OWN LUW on the target system.
      CALL FUNCTION function_module
        DESTINATION rfc_destination
        EXPORTING  header                = entity
        TABLES     bapi_messages         = bapi_messages
        EXCEPTIONS system_failure        = 1000 MESSAGE error_text
                   communication_failure = 1001 MESSAGE error_text
                   OTHERS                = 1002.

      return_code = sy-subrc.
    ENDIF.

    " ---------------------------------------------------------------
    " 3) An RFC/communication failure is a TECHNICAL problem (5xx-class),
    "    not a business rejection. Do not flatten it into a business
    "    exception, and do not expose raw internal text to the client.
    " ---------------------------------------------------------------
    IF return_code <> 0.
      " <-- WRITE error_text TO THE APPLICATION LOG HERE.
      "     It holds the RFC or exception text, which can disclose program,
      "     table and structure names - never put it into the response
      "     (GW Rule 5.5, ABAPGuide Rule 8.8; ABAPGuide
      "     18-Debugging/README.md, "Application Log (BAL)").
      " zsm_msg 009: The backend system could not be reached. Please contact support.
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '009' ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                              message_container = messages ).
    ENDIF.

    " 4) Persist backend messages for support.
    IF bapi_messages IS NOT INITIAL.
      me->/iwbep/if_sb_dpc_comm_services~rfc_save_log( iv_entity_type = iv_entity_name
                                                       it_return      = bapi_messages
                                                       it_key_tab     = it_key_tab ).
    ENDIF.

    messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                      iv_add_to_response_header = abap_true ).

    " ---------------------------------------------------------------
    " 5) TRANSACTION DECISION.
    "    E / A / X mean the business operation failed -> raise (GW Rule
    "    5.4). Never commit on this path: it would persist a failed update
    "    and return HTTP 204 as if it had worked.
    " ---------------------------------------------------------------
    IF line_exists( bapi_messages[ type = 'E' ] )
    OR line_exists( bapi_messages[ type = 'A' ] )
    OR line_exists( bapi_messages[ type = 'X' ] ).
      " The remote call ran in its own LUW on the target system: roll it
      " back THERE before raising (GW Rule 6.4, ABAPGuide Rule 7.11). The
      " generated helper interface offers commit_work( ) but no rollback,
      " so the BAPI is called directly. The local branch needs nothing:
      " the framework does not commit a failed request (GW Rule 6.3).
      IF rfc_destination IS NOT INITIAL AND rfc_destination <> 'NONE'.
        CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'
          DESTINATION rfc_destination
          EXCEPTIONS system_failure        = 1000 MESSAGE error_text
                     communication_failure = 1001 MESSAGE error_text
                     OTHERS                = 1002.

        IF sy-subrc <> 0.
          " <-- WRITE error_text TO THE APPLICATION LOG HERE.
        ENDIF.
      ENDIF.

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " ---------------------------------------------------------------
    " STANDALONE REQUEST ONLY - DO NOT COPY INTO CHANGESET PROCESSING
    "
    " Remote branch only (GW Rule 6.4): the call ran in its own LUW on the
    " target system, so the commit is issued THERE - hence iv_rfc_dest.
    " Local branch: no commit. The framework commits the request's LUW
    " (GW Rules 6.1, 6.3).
    "
    " commit_work( ) is the helper of the SEGW-generated DPC. In the source
    " read for the GW rules it calls BAPI_TRANSACTION_COMMIT - locally for
    " an initial or NONE destination, otherwise on the given destination.
    " That is why the call sits inside the remote check.
    " VERSION-DEPENDENT: commit_work( ).
    " ---------------------------------------------------------------
    IF rfc_destination IS NOT INITIAL AND rfc_destination <> 'NONE'.
      me->/iwbep/if_sb_dpc_comm_services~commit_work( iv_rfc_dest = rfc_destination ).
    ENDIF.

  ENDMETHOD.

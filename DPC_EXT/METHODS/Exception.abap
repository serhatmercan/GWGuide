*&---------------------------------------------------------------------
*& Gateway error and message handling - CANONICAL REFERENCE
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& STATEMENT FRAGMENTS, not a complete method. This is the reference the
*& other DPC_EXT examples in this repository point at: paste the parts you
*& need into your own DPC_EXT method.
*&
*& THE TWO GATEWAY EXCEPTION TYPES - pick deliberately
*&
*&   /IWBEP/CX_MGW_BUSI_EXCEPTION   the request is wrong or the business
*&                                  rejected it (missing key, not found,
*&                                  validation failed, BAPI returned E).
*&                                  Client-side fault -> 4xx-class.
*&
*&   /IWBEP/CX_MGW_TECH_EXCEPTION   the system could not do its job (RFC
*&                                  communication failure, destination not
*&                                  reachable, unexpected CX_SY_*).
*&                                  Server-side fault -> 5xx-class.
*&
*& The distinction matters: monitoring, alerting, client retry logic and
*& support triage all depend on it. Do not flatten technical failures into
*& business exceptions, and do not report a business rejection as a system
*& failure.
*&
*& FOUR RULES THAT COVER MOST MISTAKES
*&   1. Populate the message container BEFORE raising, and pass it to the
*&      exception. Raising with an empty container gives the client a
*&      generic error and discards the real messages. Take the texts from
*&      zsm_msg and pass http_status_code to the business exception (GW
*&      Rules 5.1-5.3).
*&   2. Never leave a CATCH block empty. Swallowing a Gateway exception
*&      turns a backend failure into HTTP 200 with an empty payload, which
*&      a Fiori client renders as "no data" instead of an error.
*&   3. Never put raw exception text (CX_ROOT->get_text( )) into a
*&      response, and never pass a system exception as previous - the
*&      framework sends the text of the whole chain. It can disclose
*&      program, table and structure names. Log it; return a message the
*&      user can act on (GW Rule 5.5).
*&   4. Detecting an error and only writing it to a log is not error
*&      handling - if you do not raise, the client sees HTTP 200/201/204
*&      and believes the operation succeeded.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              activated, carrier zcl_zsm_dpc_7b_b (live sections
*&              1-4 in a xxxset_get_entity redefinition; stand-ins
*&              entry_key, row, column, invalid_value, return_code)
*&---------------------------------------------------------------------


*&---------------------------------------------------------------------
*& 1) The standard pattern: BAPI/RFC result -> messages -> exception
*&---------------------------------------------------------------------
DATA bapi_messages TYPE bapiret2_t.

DATA(messages)         = mo_context->get_message_container( ).
" get_entity_type_name( ) returns a technical name, not a string;
" rfc_save_log( ) types iv_entity_type as string, so convert here.
DATA(entity_type_name) = CONV string( io_tech_request_context->get_entity_type_name( ) ).

" ... call your BAPI / RFC, filling bapi_messages ...

" Persist the backend messages for support. rfc_save_log( ) passes the
" return table, the entity type and the key table to the Gateway log -
" which is what makes an RFC-based DPC supportable.
"
" In the source read for the GW rules, the generated method hands the
" logger AND the message container to
" /IWBEP/CL_SB_GEN_DPC_RT_UTIL=>RFC_SAVE_LOG, so it may do more than log.
" Do not rely on it to raise: keep the E / A / X check below (GW Rule
" 5.4). VERSION-DEPENDENT: rfc_save_log( ).
" NOT A RELEASED API - verify in your system.
IF bapi_messages IS NOT INITIAL.
  me->/iwbep/if_sb_dpc_comm_services~rfc_save_log( iv_entity_type = entity_type_name
                                                   it_return      = bapi_messages
                                                   it_key_tab     = it_key_tab ).
ENDIF.

" Surface ALL messages (S / W / I as well as errors) to the client.
" iv_add_to_response_header = abap_true puts them into the sap-message
" response header, which is what Fiori/UI5 reads.
messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                  iv_add_to_response_header = abap_true ).

" Decide. E (error) and A (abort) mean failure; X is treated as a failure
" too, as a defensive check (ABAPGuide Rule 6.9, GW Rule 5.4). Checking
" only 'E' misses aborts.
IF line_exists( bapi_messages[ type = 'E' ] )
OR line_exists( bapi_messages[ type = 'A' ] )
OR line_exists( bapi_messages[ type = 'X' ] ).
  " The business exception has no default HTTP status: always pass one
  " (GW Rule 5.1).
  RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                          message_container = messages
                          http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
ENDIF.

" Only past this point may the operation be treated as successful. A CRUD
" method still issues no commit: the framework commits the request (GW
" Rules 6.1, 6.3). Only a remote BAPI is committed, on its own
" destination (GW Rule 6.4). See the root README, "Transaction Handling
" (SAP LUW)".


*&---------------------------------------------------------------------
*& 2) Free text vs message class
*&---------------------------------------------------------------------

" WRONG - DO NOT COPY. add_message_text_only( ) with a literal: not
" translatable, no placeholders, and no message class and number for the
" error code of the response (GW Rules 5.2, 5.3):
*messages->add_message_text_only( iv_msg_type = 'E'
*                                 iv_msg_text = 'Entity not found' ).

" RIGHT - add_message( ) with a message of zsm_msg (SE91). Translatable,
" and placeholders &1..&4 are filled from iv_msg_v1..v4 (GW Rule 5.3).
" zsm_msg 001: Entry with key &1 not found
messages->add_message( iv_msg_type   = 'E'
                       iv_msg_id     = 'ZSM_MSG'
                       iv_msg_number = '001'
                       iv_msg_v1     = CONV #( entry_key ) ).

" Note the parameter names: iv_msg_id is the message CLASS, iv_msg_number
" the message number. Passing free text into iv_msg_id truncates it to the
" message-id field length and produces a meaningless message. Four
" placeholders:
" zsm_msg 013: Invalid date format in row &1, column &2 (&3). Expected
"              format: &4
messages->add_message( iv_msg_type   = 'E'
                       iv_msg_id     = 'ZSM_MSG'
                       iv_msg_number = '013'
                       iv_msg_v1     = CONV #( row )
                       iv_msg_v2     = CONV #( column )
                       iv_msg_v3     = CONV #( invalid_value )
                       iv_msg_v4     = CONV #( '31.12.2024' ) ).


*&---------------------------------------------------------------------
*& 3) Technical failure - do NOT report it as a business error
*&---------------------------------------------------------------------
IF return_code <> 0.                   " e.g. RFC communication_failure
  " The technical exception defaults to HTTP 500 (GW Rule 5.1).
  " zsm_msg 009: The backend system could not be reached. Please contact support.
  messages->add_message( iv_msg_type   = 'E'
                         iv_msg_id     = 'ZSM_MSG'
                         iv_msg_number = '009' ).

  RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                          message_container = messages ).
ENDIF.


*&---------------------------------------------------------------------
*& 4) Wrapping an unexpected exception
*&---------------------------------------------------------------------
TRY.
    " ... call that may raise something unexpected ...

  CATCH /iwbep/cx_mgw_base_exception INTO DATA(gateway_error).
    " A Gateway exception raised inside the TRY already carries its
    " category and HTTP status: pass it on unchanged, so that cx_root
    " below does not report a business rejection as technical.
    RAISE EXCEPTION gateway_error.

  CATCH cx_root INTO DATA(unexpected_error).
    " Log the unexpected exception, then raise WITHOUT it as previous. The
    " framework puts the text and class name of every exception in the
    " chain into the error details of the response, so a system exception
    " as previous discloses what get_text( ) would (GW Rule 5.5). The
    " cause is kept in the log, not in the chain. Own zcx_zsm_ exceptions
    " may stay previous (GW Rule 4.7).
    " <-- WRITE unexpected_error TO THE APPLICATION LOG HERE.
    "     ABAPGuide Rule 8.8; ABAPGuide 18-Debugging/README.md,
    "     "Application Log (BAL)".
    " zsm_msg 010: The request could not be processed. Please contact support.
    messages->add_message( iv_msg_type   = 'E'
                           iv_msg_id     = 'ZSM_MSG'
                           iv_msg_number = '010' ).

    RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                            message_container = messages ).
ENDTRY.


*&---------------------------------------------------------------------
*& 5) Calling super - what NOT to do
*&---------------------------------------------------------------------

" WRONG - DO NOT COPY.
" The failure disappears and the client gets an empty HTTP 200:
*    TRY.
*        super->xxxset_get_entityset( ... ).
*      CATCH /iwbep/cx_mgw_busi_exception.
*      CATCH /iwbep/cx_mgw_tech_exception.
*    ENDTRY.

" WRONG - DO NOT COPY.
" A technical failure is misreported as a business error, and super's
" own message container is thrown away:
*    CATCH /iwbep/cx_mgw_tech_exception.
*      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
*                              message_container = me->/iwbep/if_mgw_conv_srv_runtime~get_message_container( ) ).

" RIGHT - simply do not catch it. Let the framework map the exception the
" caller raised to the correct HTTP status:
*    super->xxxset_get_entityset( ... ).

" Also RIGHT - catch it to add context, then re-raise the SAME category
" with the original exception and its status preserved. A business
" exception may stay previous: its text is the business message already
" meant for the user, not system text (GW Rule 5.5).
" zsm_msg 012: Could not read the requested list
*    TRY.
*        super->xxxset_get_entityset( ... ).
*      CATCH /iwbep/cx_mgw_busi_exception INTO DATA(business_error).
*        messages->add_message( iv_msg_type   = 'E'
*                               iv_msg_id     = 'ZSM_MSG'
*                               iv_msg_number = '012' ).
*
*        RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
*                                message_container = messages
*                                http_status_code  = business_error->http_status_code
*                                previous          = business_error ).
*    ENDTRY.


*&---------------------------------------------------------------------
*& 6) Where to look when something goes wrong
*&---------------------------------------------------------------------
"   /IWFND/ERROR_LOG   hub-side errors (frontend server)
"   /IWBEP/ERROR_LOG   backend-side errors (where rfc_save_log writes)
"   /IWFND/GW_CLIENT   reproduce the request directly against the hub
"   ST22 / SM21        short dumps and system log for technical failures

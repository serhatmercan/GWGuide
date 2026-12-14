*&---------------------------------------------------------------------
*& EXECUTE_ACTION - OData V2 Function Imports
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& Two INDEPENDENT reference method bodies. They are NOT meant to be
*& pasted together into one DPC_EXT class - each is an alternative
*& implementation of the same generated method. Types and function module
*& names are placeholders.
*&
*& TERMINOLOGY (OData V2 / SAP Gateway)
*& A non-CRUDQ operation is a FUNCTION IMPORT. It is modelled in SEGW
*& under "Function Imports" and implemented in
*& /IWBEP/IF_MGW_APPL_SRV_RUNTIME~EXECUTE_ACTION. These are not OData V4
*& actions/functions and not RAP actions.
*&
*& HTTP METHOD
*& A function import is modelled for GET or POST:
*&   GET  - read-only. Safe and idempotent, may be prefetched or cached.
*&   POST - anything that CHANGES BUSINESS STATE.
*& Model state-changing function imports as POST. A state-changing GET may
*& be triggered by a browser prefetch, a proxy or a plain link, and in SAP
*& Gateway it also bypasses CSRF token enforcement, which only applies to
*& modifying HTTP methods.
*&
*& AVAILABLE CONTEXT
*& EXECUTE_ACTION receives iv_action_name, it_parameter,
*& io_tech_request_context and exports er_data. It has NO it_key_tab and
*& no entity name - a function import addresses no entity, so
*& entity-oriented logging parameters are not available here.
*&
*& AUTHORIZATION BOUNDARY
*& Gateway authenticates the caller and checks service access; it does not
*& authorize the operation the function import performs. Enforce the
*& application's own authorization before acting. No authorization object
*& is invented in this repository.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14
*&   Example 1  activated, carrier zcl_zsm_dpc_7b_a
*&   Example 2  syntax-checked only (carrier zcl_zsm_dpc_7b_g;
*&              placeholder zcl_zsm_material_checker not created)
*&---------------------------------------------------------------------


*&---------------------------------------------------------------------
*& Example 1 - function import calling a business function module
*&---------------------------------------------------------------------
  METHOD /iwbep/if_mgw_appl_srv_runtime~execute_action.

    DATA result        TYPE zcl_zsm_mpc_ext=>ts_action_result.
    DATA bapi_messages TYPE bapiret2_t.

    DATA(messages) = mo_context->get_message_container( ).

    " ---------------------------------------------------------------
    " 1) Dispatch. An unknown function import must NOT return an empty
    "    HTTP 200 - that hides a modelling/typo error from the caller.
    " ---------------------------------------------------------------
    IF iv_action_name <> 'GetResult'.
      " An operation the service does not offer: answer 501, as the
      " framework does (GW Rule 4.1).
      " zsm_msg 005: Function import &1 is not supported
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '005'
                             iv_msg_v1     = CONV #( iv_action_name ) ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_tech_exception=>gcs_http_status_codes-not_implemented ).
    ENDIF.

    " ---------------------------------------------------------------
    " 2) Parameters.
    "    get_converted_parameters( ) fills a structure of the generated
    "    parameter type with CONVERSION EXITS ALREADY APPLIED - the same
    "    relationship that get_converted_keys( ) has to get_keys( ).
    "    Prefer it over get_parameters( ), which returns raw external
    "    values you would have to convert yourself.
    "    SEGW names the generated parameter type ts_<function import>,
    "    with no _params suffix: GetResult -> ts_getresult.
    " ---------------------------------------------------------------
    DATA input_parameters TYPE zcl_zsm_mpc_ext=>ts_getresult.

    io_tech_request_context->get_converted_parameters( IMPORTING es_parameter_values = input_parameters ).

    IF input_parameters-key IS INITIAL.
      " zsm_msg 006: Parameter &1 is required
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '006'
                             iv_msg_v1     = 'Key' ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " Raw parameters, if you need the external value exactly as sent:
*    DATA(raw_parameters) = io_tech_request_context->get_parameters( ).
*    " The name here is the technical (upper-case) parameter name
*    " [verify in your system].
*    DATA(raw_key) = VALUE #( raw_parameters[ name = 'KEY' ]-value OPTIONAL ).

    " ---------------------------------------------------------------
    " 3) <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    " ---------------------------------------------------------------

    " ---------------------------------------------------------------
    " 4) Call the business API.
    " ---------------------------------------------------------------
    CALL FUNCTION 'ZSM_FM_READ_RESULT'
      EXPORTING lookup_key    = input_parameters-key
      IMPORTING result        = result
      TABLES    bapi_messages = bapi_messages.

    " ---------------------------------------------------------------
    " 5) Messages first, then the decision.
    "    E and A mean failure; X is treated as a failure too, as a
    "    defensive check (GW Rule 5.4). Checking only 'E' misses aborts.
    "    Populate the container BEFORE raising and pass it to the
    "    exception, otherwise the client gets a generic Gateway error and
    "    the real messages are lost.
    " ---------------------------------------------------------------
    messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                      iv_add_to_response_header = abap_true ).

    IF line_exists( bapi_messages[ type = 'E' ] )
    OR line_exists( bapi_messages[ type = 'A' ] )
    OR line_exists( bapi_messages[ type = 'X' ] ).
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " ---------------------------------------------------------------
    " 6) A function import that changes business state is modelled as
    "    POST and follows the CRUD rules: validate the return table and
    "    raise on failure, but issue no commit - the framework commits the
    "    request (GW Rules 6.1, 6.3). See the root README, "Transaction
    "    Handling (SAP LUW)". A read-only function import (as modelled
    "    here, HTTP GET) writes nothing.
    " ---------------------------------------------------------------

    " ---------------------------------------------------------------
    " 7) Return the modelled return type.
    " ---------------------------------------------------------------
    copy_data_to_ref( EXPORTING is_data = result
                      CHANGING  cr_data = er_data ).

  ENDMETHOD.


*&---------------------------------------------------------------------
*& Example 2 - minimal read-only function import
*&---------------------------------------------------------------------
  METHOD /iwbep/if_mgw_appl_srv_runtime~execute_action.

    DATA(messages) = mo_context->get_message_container( ).

    IF iv_action_name <> 'CheckMaterial'.
      " An operation the service does not offer: answer 501, as the
      " framework does (GW Rule 4.1).
      " zsm_msg 005: Function import &1 is not supported
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '005'
                             iv_msg_v1     = CONV #( iv_action_name ) ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_tech_exception=>gcs_http_status_codes-not_implemented ).
    ENDIF.

    " Generated parameter type ts_<function import>, no _params suffix.
    DATA input_parameters TYPE zcl_zsm_mpc_ext=>ts_checkmaterial.

    io_tech_request_context->get_converted_parameters( IMPORTING es_parameter_values = input_parameters ).

    IF input_parameters-material IS INITIAL.
      " zsm_msg 006: Parameter &1 is required
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '006'
                             iv_msg_v1     = 'Material' ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    "     Even a boolean existence check discloses information if the
    "     underlying object is restricted.

    TRY.
        DATA(result) = VALUE zcl_zsm_mpc_ext=>ts_material_check(
                                 material = input_parameters-material
                                 exists   = NEW zcl_zsm_material_checker( )->check_exists(
                                                    material = input_parameters-material ) ).

      CATCH /iwbep/cx_mgw_base_exception INTO DATA(gateway_error).
        " A Gateway exception raised inside the TRY already carries its
        " category and HTTP status: pass it on unchanged, so that cx_root
        " below does not report a business rejection as technical.
        RAISE EXCEPTION gateway_error.

      CATCH cx_root INTO DATA(unexpected_error).
        " An unexpected failure is TECHNICAL, not a business rejection,
        " and its raw text must not reach the client - it can disclose
        " program, table and structure names. That includes PREVIOUS: the
        " framework puts the text and class name of every exception in the
        " chain into the error details (GW Rule 5.5).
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

    copy_data_to_ref( EXPORTING is_data = result
                      CHANGING  cr_data = er_data ).

  ENDMETHOD.

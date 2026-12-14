*&---------------------------------------------------------------------
*& CREATE_DEEP_ENTITY - create a composite object (header + children)
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& Independent reference method body. Types (zcl_zsm_mpc_ext=>ts_deep,
*& zsm_s_header, zsm_tt_item) and FM ZSM_FM_CREATE_DEEP_HEADER are
*& placeholders for the artefacts your own SEGW project generates.
*&
*& AUTHORIZATION BOUNDARY
*& SAP Gateway authenticates the caller and checks that the user may reach
*& the SERVICE. It does not authorize the BUSINESS operation. This example
*& shows Gateway plumbing only: production code must enforce the business
*& authorization appropriate to the application - either here, before the
*& call, or verifiably inside the called function module. No authorization
*& object is invented in this repository.
*&
*& TRANSACTION (SAP LUW)
*& The framework commits a standalone request after this method returns
*& without an exception, and a changeset after CHANGESET_END (GW Rules
*& 6.1, 6.3). This method therefore issues no commit.
*&
*& Validate the business return table FIRST and raise on failure (GW Rule
*& 5.4). A failed request is not rolled back by the framework, so it must
*& leave nothing behind (GW Rule 6.3). See the root README, "Transaction
*& Handling (SAP LUW)".
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              syntax-checked only (carrier zcl_zsm_dpc_create_deep;
*&              placeholders zsm_s_header, zsm_tt_item not created)
*&---------------------------------------------------------------------

  METHOD /iwbep/if_mgw_appl_srv_runtime~create_deep_entity.

    DATA bapi_messages TYPE bapiret2_t.

    CASE iv_entity_name.
      WHEN 'Header'.

        DATA deep_entity TYPE zcl_zsm_mpc_ext=>ts_deep.

        DATA(messages) = mo_context->get_message_container( ).

        " ---------------------------------------------------------------
        " 1) Read the deep request payload.
        "    A malformed payload is a client error - do not continue as if
        "    the read had succeeded.
        " ---------------------------------------------------------------
        TRY.
            io_data_provider->read_entry_data( IMPORTING es_data = deep_entity ).
          CATCH /iwbep/cx_mgw_tech_exception.
            " The framework's exception is not passed as previous: its
            " text would reach the error details of the response (GW
            " Rule 5.5).
            " zsm_msg 003: Request payload could not be read
            messages->add_message( iv_msg_type   = 'E'
                                   iv_msg_id     = 'ZSM_MSG'
                                   iv_msg_number = '003' ).

            RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                                    message_container = messages
                                    http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
        ENDTRY.

        " ---------------------------------------------------------------
        " 2) Split the deep structure into the flat structures the
        "    business API expects. The nested component names (items)
        "    mirror the navigation properties - see MPC_EXT/TYPES/Types.abap.
        " ---------------------------------------------------------------
        DATA(flat_header) = CORRESPONDING zsm_s_header( deep_entity ).
        DATA(flat_items)  = CORRESPONDING zsm_tt_item( deep_entity-items ).

        " ---------------------------------------------------------------
        " 3) Call the business API.
        " ---------------------------------------------------------------
        CALL FUNCTION 'ZSM_FM_CREATE_DEEP_HEADER'
          EXPORTING header         = flat_header
          IMPORTING created_header = flat_header " server-assigned keys come back here
          TABLES    items          = flat_items
                    bapi_messages  = bapi_messages.

        " ---------------------------------------------------------------
        " 4) Persist the backend messages for support (Gateway error log).
        " ---------------------------------------------------------------
        IF bapi_messages IS NOT INITIAL.
          me->/iwbep/if_sb_dpc_comm_services~rfc_save_log( iv_entity_type = iv_entity_name
                                                           it_return      = bapi_messages
                                                           it_key_tab     = it_key_tab ).
        ENDIF.

        " ---------------------------------------------------------------
        " 5) SUCCESS DECISION - the important part.
        "    E (error) and A (abort) mean the operation failed; X is
        "    treated as a failure too, as a defensive check (ABAPGuide
        "    Rule 6.9, GW Rule 5.4). On failure: surface the messages and
        "    raise. Never commit - a commit would persist a partially
        "    created composite object.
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

        " No commit here: the framework commits this request after the
        " method returns, and a changeset after CHANGESET_END (GW Rules
        " 6.1, 6.3). A commit inside a changeset with several operations
        " would break its atomicity.

        " ---------------------------------------------------------------
        " 6) Return the CREATED entity, not the request payload, so the
        "    client learns the server-assigned key.
        " ---------------------------------------------------------------
        deep_entity = CORRESPONDING #( BASE ( deep_entity ) flat_header ).
        deep_entity-items = CORRESPONDING #( flat_items ).

        copy_data_to_ref( EXPORTING is_data = deep_entity
                          CHANGING  cr_data = er_deep_entity ).

      WHEN OTHERS.
        " An unsupported deep-create target must not return an empty 201.
        " It is an operation the service does not offer: answer 501, as
        " the framework does (GW Rule 4.1).
        DATA(unsupported_entity_messages) = mo_context->get_message_container( ).
        " zsm_msg 004: Operation &1 is not supported for entity &2
        unsupported_entity_messages->add_message( iv_msg_type   = 'E'
                                                  iv_msg_id     = 'ZSM_MSG'
                                                  iv_msg_number = '004'
                                                  iv_msg_v1     = 'CREATE_DEEP_ENTITY'
                                                  iv_msg_v2     = CONV #( iv_entity_name ) ).

        RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                                message_container = unsupported_entity_messages
                                http_status_code  = /iwbep/cx_mgw_tech_exception=>gcs_http_status_codes-not_implemented ).
    ENDCASE.

  ENDMETHOD.

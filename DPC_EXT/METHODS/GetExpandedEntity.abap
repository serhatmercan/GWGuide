*&---------------------------------------------------------------------
*& GET_EXPANDED_ENTITY - custom $expand handling for a SINGLE entity
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& Independent reference method body. Not intended to be pasted together
*& with the other files into one DPC_EXT class. Types such as
*& zcl_zsm_mpc_ext=>ts_header_deep and FM ZSM_FM_READ_DEEP_HEADER are
*& placeholders.
*&
*& Routing reminder:
*&   GET .../HeaderSet('1')?$expand=HeaderToItemNav
*&       -> GET_EXPANDED_ENTITY    (ER_ENTITY)
*&   GET .../HeaderSet?$expand=HeaderToItemNav
*&       -> GET_EXPANDED_ENTITYSET (ER_ENTITYSET)
*&
*& SIGNATURE
*& The super call below matches the documented interface of
*& /IWBEP/IF_MGW_APPL_SRV_RUNTIME~GET_EXPANDED_ENTITY:
*&
*&   IMPORTING  iv_entity_name  iv_entity_set_name  iv_source_name
*&              it_key_tab  it_navigation_path
*&              io_expand  io_tech_request_context
*&   EXPORTING  er_entity  es_response_context
*&              et_expanded_clauses  et_expanded_tech_clauses
*&
*& A single entity is addressed by key, so this method receives NO query
*& options: no is_paging, no it_filter_select_options, no it_order and no
*& iv_filter_string. Those belong to GET_EXPANDED_ENTITYSET.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              syntax-checked only (carrier zcl_zsm_dpc_7b_e;
*&              placeholders zsm_s_header, zsm_tt_item,
*&              zsm_tt_object not created)
*&---------------------------------------------------------------------

  METHOD /iwbep/if_mgw_appl_srv_runtime~get_expanded_entity.

    DATA deep_entity    TYPE zcl_zsm_mpc_ext=>ts_header_deep.
    DATA header         TYPE zsm_s_header.
    DATA header_items   TYPE zsm_tt_item.
    DATA header_objects TYPE zsm_tt_object.
    DATA bapi_messages  TYPE bapiret2_t.
    DATA has_error      TYPE abap_bool.

    CASE io_tech_request_context->get_entity_type_name( ).
      WHEN 'Header'.

        " ---------------------------------------------------------------
        " 1) Key extraction (GW Rule 4.4).
        "    get_converted_keys( ) fills the generated key structure in the
        "    INTERNAL format, with the conversion exit already applied.
        "    The generated type carries the real domain of the key - never
        "    a hand-typed CHAR1, which silently truncates.
        " ---------------------------------------------------------------
        DATA keys TYPE zcl_zsm_mpc_ext=>ts_header.

        io_tech_request_context->get_converted_keys( IMPORTING es_key_values = keys ).

        DATA(messages) = mo_context->get_message_container( ).

        IF keys-key IS INITIAL.
          " Missing key is a client error, not a silent empty response.
          " zsm_msg 002: Key &1 is missing in the request
          messages->add_message( iv_msg_type   = 'E'
                                 iv_msg_id     = 'ZSM_MSG'
                                 iv_msg_number = '002'
                                 iv_msg_v1     = 'Key' ).

          RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                                  message_container = messages
                                  http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
        ENDIF.

        " ---------------------------------------------------------------
        " 2) <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
        "    Then read header + children in one backend call.
        " ---------------------------------------------------------------
        CALL FUNCTION 'ZSM_FM_READ_DEEP_HEADER'
          EXPORTING header_key    = keys-key
          IMPORTING has_error     = has_error
                    header        = header
          TABLES    items         = header_items
                    objects       = header_objects
                    bapi_messages = bapi_messages.

        " ---------------------------------------------------------------
        " 3) A backend failure must not be reported as an empty success.
        "    Check E, A and X (GW Rule 5.4).
        " ---------------------------------------------------------------
        IF has_error = abap_true
        OR line_exists( bapi_messages[ type = 'E' ] )
        OR line_exists( bapi_messages[ type = 'A' ] )
        OR line_exists( bapi_messages[ type = 'X' ] ).
          messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                            iv_add_to_response_header = abap_true ).

          RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                                  message_container = messages
                                  http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
        ENDIF.

        " ---------------------------------------------------------------
        " 4) Not found.
        "    OData V2 expects 404 for a GET on a non-existent entity.
        "    Raise a business exception that names the key, with an
        "    explicit 404: the business exception has no default HTTP
        "    status (GW Rules 4.5, 5.1).
        " ---------------------------------------------------------------
        IF header IS INITIAL.
          " zsm_msg 001: Entry with key &1 not found
          messages->add_message( iv_msg_type   = 'E'
                                 iv_msg_id     = 'ZSM_MSG'
                                 iv_msg_number = '001'
                                 iv_msg_v1     = CONV #( keys-key ) ).

          RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                                  message_container = messages
                                  http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-not_found ).
        ENDIF.

        " ---------------------------------------------------------------
        " 5) Build ONE deep structure and return exactly that structure.
        "    Nested component names follow the navigation properties
        "    (GW Rules 2.6, 3.5).
        " ---------------------------------------------------------------
        deep_entity = VALUE #( BASE CORRESPONDING #( header )
                               headertoitemnav   = CORRESPONDING #( header_items )
                               headertoobjectnav = CORRESPONDING #( header_objects ) ).

        copy_data_to_ref( EXPORTING is_data = deep_entity
                          CHANGING  cr_data = er_entity ).

        " Tell the framework which $expand clauses were resolved here,
        " otherwise it will try to resolve them again (GW Rule 4.6).
        et_expanded_tech_clauses = VALUE #( ( `HEADERTOITEMNAV` ) ( `HEADERTOOBJECTNAV` ) ).

        messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                          iv_add_to_response_header = abap_true ).

      WHEN OTHERS.
        " Delegate everything else - and let framework exceptions propagate.
        super->/iwbep/if_mgw_appl_srv_runtime~get_expanded_entity(
          EXPORTING iv_entity_name           = iv_entity_name
                    iv_entity_set_name       = iv_entity_set_name
                    iv_source_name           = iv_source_name
                    it_key_tab               = it_key_tab
                    it_navigation_path       = it_navigation_path
                    io_expand                = io_expand
                    io_tech_request_context  = io_tech_request_context
          IMPORTING er_entity                = er_entity
                    es_response_context      = es_response_context
                    et_expanded_clauses      = et_expanded_clauses
                    et_expanded_tech_clauses = et_expanded_tech_clauses ).
    ENDCASE.

  ENDMETHOD.

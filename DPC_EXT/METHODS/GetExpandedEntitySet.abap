*&---------------------------------------------------------------------
*& GET_EXPANDED_ENTITYSET - custom $expand handling for a collection
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& This file contains INDEPENDENT reference method bodies.
*& They are NOT meant to be pasted together into one DPC_EXT class:
*&   - each METHOD block is a separate, self-contained example
*&   - identifiers such as zcl_zsm_mpc_ext, zsm_* and
*&     ZSM_FM_READ_DEEP_HEADERS are placeholders - replace them with the
*&     types your SEGW project generated
*&   - helper objects (mo_context, data_provider_facade, ...) come
*&     from the generated DPC class
*&
*& Implement GET_EXPANDED_ENTITYSET (not GET_EXPANDED_ENTITY) whenever a
*& COLLECTION is requested with $expand. The framework routes:
*&   GET .../HeaderSet('1')?$expand=Items  -> GET_EXPANDED_ENTITY    (ER_ENTITY)
*&   GET .../HeaderSet?$expand=Items       -> GET_EXPANDED_ENTITYSET (ER_ENTITYSET)
*&
*& SIGNATURE
*& The super call below matches the documented interface of
*& /IWBEP/IF_MGW_APPL_SRV_RUNTIME~GET_EXPANDED_ENTITYSET:
*&
*&   IMPORTING  iv_entity_name  iv_entity_set_name  iv_source_name
*&              it_filter_select_options  it_order  is_paging
*&              it_navigation_path  it_key_tab
*&              iv_filter_string  iv_search_string
*&              io_expand  io_tech_request_context
*&   EXPORTING  er_entityset  es_response_context
*&              et_expanded_clauses  et_expanded_tech_clauses
*&
*& Note the difference from GET_EXPANDED_ENTITY: the entity-SET variant
*& additionally receives the query options (filter / order / paging /
*& filter string) and exports ER_ENTITYSET instead of ER_ENTITY.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14
*&   first body          syntax-checked only (carrier
*&                       zcl_zsm_dpc_expanded_set; placeholders
*&                       zsm_s_header, zsm_tt_item, zsm_tt_object,
*&                       zsm_e_header_key not created)
*&   multi-level example activated after a fix, carrier
*&                       zcl_zsm_dpc_expanded_multi
*&---------------------------------------------------------------------

  " GET_EXPANDED_ENTITYSET: read header + children in one backend call and
  " report the navigation properties that were resolved here.
  METHOD /iwbep/if_mgw_appl_srv_runtime~get_expanded_entityset.

    DATA deep_entities  TYPE STANDARD TABLE OF zcl_zsm_mpc_ext=>ts_deep WITH DEFAULT KEY.
    DATA header         TYPE zsm_s_header.
    DATA header_items   TYPE zsm_tt_item.
    DATA header_objects TYPE zsm_tt_object.
    DATA bapi_messages  TYPE bapiret2_t.
    DATA has_error      TYPE abap_bool.

    CASE io_tech_request_context->get_entity_type_name( ).
      WHEN 'Deep'.

        " ---------------------------------------------------------------
        " 1) $filter -> ABAP range
        "    convert_select_option( ) applies the conversion exit and
        "    preserves the real sign/option semantics (EQ, BT, CP, ...).
        " ---------------------------------------------------------------
        DATA(request_filter) = io_tech_request_context->get_filter( ).
        DATA header_key_range TYPE RANGE OF zsm_e_header_key.

        LOOP AT request_filter->get_filter_select_options( ) ASSIGNING FIELD-SYMBOL(<select_option>).
          CASE <select_option>-property.
            WHEN 'Key'.
              request_filter->convert_select_option( EXPORTING is_select_option = <select_option>
                                                     IMPORTING et_select_option = header_key_range ).
          ENDCASE.
        ENDLOOP.

        " ---------------------------------------------------------------
        " 2) Read header + children in ONE backend call.
        "    Pass the whole range - do not silently reduce a multi-value
        "    filter to its first entry.
        " ---------------------------------------------------------------
        CALL FUNCTION 'ZSM_FM_READ_DEEP_HEADERS'
          EXPORTING header_key_range = header_key_range
          IMPORTING has_error        = has_error
                    header           = header
          TABLES    items            = header_items
                    objects          = header_objects
                    bapi_messages    = bapi_messages.

        " ---------------------------------------------------------------
        " 3) Backend failure must NOT become an empty HTTP 200.
        "    Check E, A and X (GW Rule 5.4).
        " ---------------------------------------------------------------
        DATA(messages) = mo_context->get_message_container( ).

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
        " 4) Build the deep line.
        "    The nested component names (ITEMS / OBJECTS) must match the
        "    navigation properties of the entity type - see
        "    MPC_EXT/TYPES/Types.abap.
        " ---------------------------------------------------------------
        APPEND VALUE #( BASE CORRESPONDING #( header )
                        items   = CORRESPONDING #( header_items )
                        objects = CORRESPONDING #( header_objects ) ) TO deep_entities.

        " Alternative construction style - functionally equivalent, pick ONE:
*        APPEND INITIAL LINE TO deep_entities ASSIGNING FIELD-SYMBOL(<deep_entity>).
*        <deep_entity>         = CORRESPONDING #( header ).
*        <deep_entity>-items   = CORRESPONDING #( header_items ).
*        <deep_entity>-objects = CORRESPONDING #( header_objects ).

        " ---------------------------------------------------------------
        " 5) Return the collection and declare which $expand clauses this
        "    method already resolved. Without et_expanded_tech_clauses the
        "    framework tries to resolve them again.
        "    et_expanded_tech_clauses -> technical (ABAP) component names.
        " ---------------------------------------------------------------
        copy_data_to_ref( EXPORTING is_data = deep_entities
                          CHANGING  cr_data = er_entityset ).

        et_expanded_tech_clauses = VALUE #( ( `ITEMS` ) ( `OBJECTS` ) ).

        " Non-error messages (S / W / I) still belong in the response.
        messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                          iv_add_to_response_header = abap_true ).

      WHEN OTHERS.
        " Everything this method does not handle itself must fall back to
        " the generated implementation - and its exceptions must propagate.
        super->/iwbep/if_mgw_appl_srv_runtime~get_expanded_entityset(
          EXPORTING iv_entity_name           = iv_entity_name
                    iv_entity_set_name       = iv_entity_set_name
                    iv_source_name           = iv_source_name
                    it_filter_select_options = it_filter_select_options
                    is_paging                = is_paging
                    it_key_tab               = it_key_tab
                    it_navigation_path       = it_navigation_path
                    it_order                 = it_order
                    iv_filter_string         = iv_filter_string
                    iv_search_string         = iv_search_string
                    io_expand                = io_expand
                    io_tech_request_context  = io_tech_request_context
          IMPORTING er_entityset             = er_entityset
                    es_response_context      = es_response_context
                    et_expanded_clauses      = et_expanded_clauses
                    et_expanded_tech_clauses = et_expanded_tech_clauses ).
    ENDCASE.

  ENDMETHOD.


*&---------------------------------------------------------------------
*& Independent example - multi-level deep structure (header -> items -> details)
*&
*& Shows the SHAPE of a two-level expand. The data is hard-coded on
*& purpose so the nesting is readable; replace it with your own read
*& logic.
*&---------------------------------------------------------------------
  METHOD /iwbep/if_mgw_appl_srv_runtime~get_expanded_entityset.

    CASE io_tech_request_context->get_entity_type_name( ).
      WHEN 'Header'.

        DATA sample_details TYPE STANDARD TABLE OF zcl_zsm_mpc_ext=>ts_detail    WITH DEFAULT KEY.
        DATA sample_items   TYPE STANDARD TABLE OF zcl_zsm_mpc_ext=>ts_multi_item_deep WITH DEFAULT KEY.
        DATA sample_headers TYPE STANDARD TABLE OF zcl_zsm_mpc_ext=>ts_multi_deep      WITH DEFAULT KEY.

        " Sample data only - each row carries its own components.
        sample_details = VALUE #( ( id = '01' key = '001' type = 'ABC' message = 'Test I'   )
                                  ( id = '01' key = '001' type = 'ABC' message = 'Test II'  )
                                  ( id = '01' key = '001' type = 'DEF' message = 'Test III' )
                                  ( id = '01' key = '002' type = 'ABC' message = 'Test IV'  )
                                  ( id = '01' key = '002' type = 'GHI' message = 'Test V'   ) ).

        sample_items = VALUE #( ( id      = '01'
                                  key     = '001'
                                  text    = 'Text'
                                  details = CORRESPONDING #( sample_details ) ) ).

        sample_headers = VALUE #( ( id    = '01'
                                    value = 'JDOE'
                                    items = CORRESPONDING #( sample_items ) ) ).

        copy_data_to_ref( EXPORTING is_data = sample_headers
                          CHANGING  cr_data = er_entityset ).

        " $expand=Items/Details is resolved here, so the PATH is declared,
        " with the technical names joined by "/". Separate entries
        " `ITEMS` and `DETAILS` describe two first-level expands; the
        " framework's tree does not match them, marks nothing as handled
        " and reads the details again through the navigation (GW Rule
        " 4.6).
        et_expanded_tech_clauses = VALUE #( ( `ITEMS/DETAILS` ) ).

      WHEN OTHERS.
        super->/iwbep/if_mgw_appl_srv_runtime~get_expanded_entityset(
          EXPORTING iv_entity_name           = iv_entity_name
                    iv_entity_set_name       = iv_entity_set_name
                    iv_source_name           = iv_source_name
                    it_filter_select_options = it_filter_select_options
                    is_paging                = is_paging
                    it_key_tab               = it_key_tab
                    it_navigation_path       = it_navigation_path
                    it_order                 = it_order
                    iv_filter_string         = iv_filter_string
                    iv_search_string         = iv_search_string
                    io_expand                = io_expand
                    io_tech_request_context  = io_tech_request_context
          IMPORTING er_entityset             = er_entityset
                    es_response_context      = es_response_context
                    et_expanded_clauses      = et_expanded_clauses
                    et_expanded_tech_clauses = et_expanded_tech_clauses ).
    ENDCASE.

  ENDMETHOD.

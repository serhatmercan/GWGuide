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
*&   GET .../HeaderSet('1')?$expand=HeaderToItemNav
*&       -> GET_EXPANDED_ENTITY    (ER_ENTITY)
*&   GET .../HeaderSet?$expand=HeaderToItemNav
*&       -> GET_EXPANDED_ENTITYSET (ER_ENTITYSET)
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
*&   Example 1  syntax-checked only (carrier zcl_zsm_dpc_7b_e;
*&              placeholders zsm_tt_header, zsm_tt_item,
*&              zsm_tt_object, zsm_e_header_key not created)
*&   Example 2  activated, carrier zcl_zsm_dpc_7b_a
*&---------------------------------------------------------------------

*&---------------------------------------------------------------------
*& Example 1 - one read for the headers of a page and their children
*&---------------------------------------------------------------------
  " Reads the headers of one page and all their children in one backend
  " call, builds one deep line per header and reports the navigation
  " properties resolved here.
  METHOD /iwbep/if_mgw_appl_srv_runtime~get_expanded_entityset.

    " Maximum page size of this entity set (GW Rule 11.2).
    CONSTANTS max_page_size TYPE i VALUE 100.

    DATA deep_entities  TYPE STANDARD TABLE OF zcl_zsm_mpc_ext=>ts_header_deep WITH DEFAULT KEY.
    DATA headers        TYPE zsm_tt_header.
    DATA header_items   TYPE zsm_tt_item.
    DATA header_objects TYPE zsm_tt_object.
    DATA bapi_messages  TYPE bapiret2_t.
    DATA has_error      TYPE abap_bool.

    CASE io_tech_request_context->get_entity_type_name( ).
      WHEN 'Header'.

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
              request_filter->convert_select_option(
                EXPORTING is_select_option             = <select_option>
                IMPORTING et_select_option             = header_key_range
                          ev_no_matching_values_found  = DATA(no_matching_values) ).

              " No match -> empty range -> every row. Return an empty
              " collection instead (GW Rule 7.3).
              IF no_matching_values = abap_true.
                RETURN.
              ENDIF.
          ENDCASE.
        ENDLOOP.

        " ---------------------------------------------------------------
        " 2) Page bound: no $top, or a larger one, means the maximum page
        "    size (GW Rule 11.2). The business API reads one page.
        " ---------------------------------------------------------------
        DATA(page_size) = io_tech_request_context->get_top( ).
        IF page_size = 0 OR page_size > max_page_size.
          page_size = max_page_size.
        ENDIF.

        DATA(rows_to_skip) = io_tech_request_context->get_skip( ).

        " ---------------------------------------------------------------
        " 3) <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
        "    Then read the headers of the page and their children in ONE
        "    backend call. Pass the whole range - do not silently reduce
        "    a multi-value filter to its first entry.
        " ---------------------------------------------------------------
        CALL FUNCTION 'ZSM_FM_READ_DEEP_HEADERS'
          EXPORTING header_key_range = header_key_range
                    max_rows         = page_size
                    rows_to_skip     = rows_to_skip
          IMPORTING has_error        = has_error
          TABLES    headers          = headers
                    items            = header_items
                    objects          = header_objects
                    bapi_messages    = bapi_messages.

        " ---------------------------------------------------------------
        " 4) Backend failure must NOT become an empty HTTP 200.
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
        " 5) One deep line PER HEADER, each with the children that carry
        "    its key. The nested component names (headertoitemnav,
        "    headertoobjectnav) follow the navigation properties - see
        "    MPC_EXT/TYPES/Types.abap.
        " ---------------------------------------------------------------
        LOOP AT headers INTO DATA(header).
          APPEND VALUE #( BASE CORRESPONDING #( header )
                          headertoitemnav   = VALUE #( FOR item IN header_items
                                                       WHERE ( id = header-id )
                                                       ( CORRESPONDING #( item ) ) )
                          headertoobjectnav = VALUE #( FOR object IN header_objects
                                                       WHERE ( id = header-id )
                                                       ( CORRESPONDING #( object ) ) ) ) TO deep_entities.
        ENDLOOP.

        " ---------------------------------------------------------------
        " 6) Return the collection and declare which $expand clauses this
        "    method already resolved. Without et_expanded_tech_clauses the
        "    framework tries to resolve them again (GW Rule 4.6).
        "    et_expanded_tech_clauses -> technical (ABAP) names of the
        "    navigation properties.
        " ---------------------------------------------------------------
        copy_data_to_ref( EXPORTING is_data = deep_entities
                          CHANGING  cr_data = er_entityset ).

        et_expanded_tech_clauses = VALUE #( ( `HEADERTOITEMNAV` ) ( `HEADERTOOBJECTNAV` ) ).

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
*& Example 2 - multi-level deep structure (header -> items -> details)
*&
*& Shows the SHAPE of a two-level expand. The data is hard-coded on
*& purpose so the nesting is readable; replace it with your own read
*& logic.
*&---------------------------------------------------------------------
  METHOD /iwbep/if_mgw_appl_srv_runtime~get_expanded_entityset.

    CASE io_tech_request_context->get_entity_type_name( ).
      WHEN 'Header'.

        DATA sample_details TYPE STANDARD TABLE OF zcl_zsm_mpc_ext=>ts_detail            WITH DEFAULT KEY.
        DATA sample_items   TYPE STANDARD TABLE OF zcl_zsm_mpc_ext=>ts_item_deep         WITH DEFAULT KEY.
        DATA sample_headers TYPE STANDARD TABLE OF zcl_zsm_mpc_ext=>ts_header_deep_multi WITH DEFAULT KEY.

        " Sample data only - each row carries its own components.
        sample_details = VALUE #( ( id = '01' key = '001' type = 'ABC' message = 'Test I'   )
                                  ( id = '01' key = '001' type = 'ABC' message = 'Test II'  )
                                  ( id = '01' key = '001' type = 'DEF' message = 'Test III' )
                                  ( id = '01' key = '002' type = 'ABC' message = 'Test IV'  )
                                  ( id = '01' key = '002' type = 'GHI' message = 'Test V'   ) ).

        sample_items = VALUE #( ( id              = '01'
                                  key             = '001'
                                  text            = 'Text'
                                  itemtodetailnav = CORRESPONDING #( sample_details ) ) ).

        sample_headers = VALUE #( ( id              = '01'
                                    value           = 'JDOE'
                                    headertoitemnav = CORRESPONDING #( sample_items ) ) ).

        copy_data_to_ref( EXPORTING is_data = sample_headers
                          CHANGING  cr_data = er_entityset ).

        " $expand=HeaderToItemNav/ItemToDetailNav is resolved here, so the
        " PATH is declared, with the technical names joined by "/".
        " Separate entries `HEADERTOITEMNAV` and `ITEMTODETAILNAV` describe
        " two first-level expands; the framework's tree does not match
        " them, marks nothing as handled and reads the details again
        " through the navigation (GW Rule 4.6).
        et_expanded_tech_clauses = VALUE #( ( `HEADERTOITEMNAV/ITEMTODETAILNAV` ) ).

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

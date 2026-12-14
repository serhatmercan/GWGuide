*&---------------------------------------------------------------------
*& GET_ENTITYSET - query a collection ($filter / $orderby / $top / $skip /
*&                 $inlinecount)
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& This file contains SIX INDEPENDENT reference method bodies. They are
*& NOT meant to be pasted together into one DPC_EXT class:
*&   - several are deliberately named xxxset_get_entityset, because each
*&     is an alternative implementation of the SAME generated method
*&   - pick ONE approach per entity set
*&   - identifiers (zcl_zsm_*, zsm_*, ...) are placeholders for the
*&     artefacts your SEGW project generated
*&   - helper objects (mo_context, data_provider_facade) come from the
*&     generated DPC class
*&
*& THE ORDER THAT MATTERS
*& For a correct OData V2 collection response the conceptual order is:
*&
*&        FILTER  ->  INLINE COUNT  ->  SORT  ->  PAGE
*&
*&   - counting AFTER filtering but BEFORE paging is what makes __count
*&     usable for a paged table
*&   - sorting BEFORE paging is what makes "page 2" mean the second page
*&     of the sorted set. Sorting a page that has already been cut is a
*&     page-local sort and is NOT globally correct.
*&
*& PERFORMANCE - AND A LIMIT OF THESE EXAMPLES
*& Examples 2 and 6 filter/sort/page IN MEMORY. That is shown because it
*& makes the semantics visible, and it is fine for small, bounded result
*& sets. It is NOT a semantically complete large-dataset implementation:
*& example 2 caps the database read for safety, and everything after that
*& cap - remaining filters, inline count, sort, paging - therefore applies
*& to a bounded SAMPLE rather than the full result set. See the note at
*& the SELECT in example 2.
*&
*& Productive services over large tables must push $filter, $orderby and
*& $top/$skip down to the data source (SELECT ... WHERE ... ORDER BY ...
*& OFFSET ... UP TO n ROWS, plus a separate COUNT(*) for $inlinecount, or
*& the equivalent RFC/CDS parameters).
*&
*& AUTHORIZATION BOUNDARY
*& Gateway authenticates the caller and checks service access; it does not
*& authorize the business data returned. Add the application's own
*& authorization to the selection or filter the result accordingly. No
*& authorization object is invented in this repository.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14
*&   Example 1  activated, carrier zcl_zsm_dpc_set_enrich
*&   Examples 2, 5  activated, carrier zcl_zsm_dpc_7b_a
*&   Example 3  activated, carrier zcl_zsm_dpc_7b_b
*&   Example 4  activated, carrier zcl_zsm_dpc_7b_c
*&   Example 6  activated, carrier zcl_zsm_dpc_7b_d
*&---------------------------------------------------------------------


*&---------------------------------------------------------------------
*& Example 1 - call super, then ENRICH the result
*&
*& Correct use: add derived/computed values to the rows super returned.
*&
*& NOT correct: re-sorting or re-filtering here. super already applied
*& filtering, ordering AND paging, so et_entityset holds only the current
*& page. Re-sorting it produces a page-local order, which looks right on
*& page 1 and is wrong on every later page. If you need custom ordering,
*& own the whole query instead - see example 2.
*&---------------------------------------------------------------------
  METHOD xxxset_get_entityset.

    super->xxxset_get_entityset( EXPORTING iv_entity_name           = iv_entity_name
                                           iv_entity_set_name       = iv_entity_set_name
                                           iv_source_name           = iv_source_name
                                           it_filter_select_options = it_filter_select_options
                                           is_paging                = is_paging
                                           it_key_tab               = it_key_tab
                                           it_navigation_path       = it_navigation_path
                                           it_order                 = it_order
                                           iv_filter_string         = iv_filter_string
                                           iv_search_string         = iv_search_string
                                           io_tech_request_context  = io_tech_request_context
                                 IMPORTING et_entityset             = et_entityset
                                           es_response_context      = es_response_context ).

    " Row-local enrichment only - does not change membership or order.
    LOOP AT et_entityset ASSIGNING FIELD-SYMBOL(<entity>).
      <entity>-display_text = |{ <entity>-key } - { <entity>-description }|.
    ENDLOOP.

    " No CATCH here on purpose: a business or technical exception raised by
    " super must reach the framework. Swallowing it would turn a backend
    " failure into HTTP 200 with an empty collection, which a Fiori client
    " renders as "no data" instead of an error.

  ENDMETHOD.


*&---------------------------------------------------------------------
*& Example 2 - own the whole query: SELECT + filter/count/sort/page
*&
*& The canonical in-memory implementation. Note the order of the four
*& steps and the conditional inline count.
*&---------------------------------------------------------------------
  METHOD xxxset_get_entityset.

    " ---------------------------------------------------------------
    " 1) $filter -> ABAP range.
    "    Use the filter object rather than hand-building the range:
    "    convert_select_option( ) applies the conversion exit AND keeps
    "    the real sign/option semantics. Hard-coding sign='I' option='EQ'
    "    silently mistranslates every BT (ge/le interval), CP
    "    (startswith/substringof), NE and exclusion filter.
    " ---------------------------------------------------------------
    DATA(request_filter) = io_tech_request_context->get_filter( ).
    DATA material_range TYPE RANGE OF matnr.

    LOOP AT request_filter->get_filter_select_options( ) ASSIGNING FIELD-SYMBOL(<select_option>).
      CASE <select_option>-property.
        WHEN 'Material'.
          request_filter->convert_select_option(
            EXPORTING is_select_option             = <select_option>
            IMPORTING et_select_option             = material_range
                      ev_no_matching_values_found  = DATA(no_matching_values) ).

          " A filter value without a match converts to an EMPTY range, and
          " an empty range selects EVERY row. Answer with an empty result
          " instead (GW Rule 7.3).
          IF no_matching_values = abap_true.
            RETURN.
          ENDIF.
      ENDCASE.
    ENDLOOP.

    " ---------------------------------------------------------------
    " 2) Read - the demonstrated filter is PUSHED DOWN to the database.
    "
    "    material_range is applied in the WHERE clause, so the Material
    "    filter is evaluated by the database and not in ABAP.
    "
    "    An EMPTY range is a no-op in Open SQL - "matnr IN @material_range"
    "    matches EVERY row when no Material filter was sent. That is the
    "    most common cause of an accidental full-table read in a Gateway
    "    service. sap:required-in-filter in MPC_EXT only tells the consumer
    "    in $metadata that the filter is expected; the DPC itself must bound
    "    the read (GW Rule 11.2) - here with the sample cap below.
    "
    "    Select the entity fields explicitly instead of SELECT *.
    " ---------------------------------------------------------------
    " <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    SELECT matnr, mtart, matkl, meins
      FROM mara
      WHERE matnr IN @material_range
      INTO CORRESPONDING FIELDS OF TABLE @et_entityset
      UP TO 5000 ROWS.                     " <- SAMPLE / SAFETY CAP, see below

    " ---------------------------------------------------------------
    " *** WHAT THE CAP COSTS - READ THIS BEFORE REUSING THE EXAMPLE ***
    "
    "    UP TO 5000 ROWS truncates at the DATABASE, i.e. BEFORE steps 3-6
    "    run. It is a safety limit that keeps this illustration bounded -
    "    it is NOT part of OData query semantics. Consequences:
    "
    "      - any $filter property OTHER than Material is evaluated in
    "        step 3, so matching rows beyond row 5000 were already
    "        discarded
    "      - the inline count in step 4 counts within the capped sample,
    "        not the true filtered total
    "      - the sort in step 5 orders the sample, so it is not a global
    "        ordering of the full result set
    "      - consequently $top/$skip in step 6 page a sample, not the set
    "
    "    This example therefore demonstrates the /IWBEP/CL_MGW_DATA_UTIL
    "    helpers and the ORDER they must run in. It is NOT a semantically
    "    complete large-dataset OData implementation.
    "
    "    For a productive service over a large table, push the work down:
    "    build the WHERE clause from ALL filtered properties, add
    "    ORDER BY for $orderby, and use OFFSET/UP TO n ROWS driven by
    "    $skip/$top - then a separate COUNT(*) for $inlinecount. Only the
    "    remainder that genuinely cannot be pushed down belongs in memory.
    " ---------------------------------------------------------------

    " ---------------------------------------------------------------
    " 3) FILTER - apply any remaining $filter properties in memory.
    "    (Material was already handled by the database above.)
    "    VERSION-DEPENDENT: data utility.
    "    NOT A RELEASED API - verify in your system.
    "    /IWBEP/CL_MGW_DATA_UTIL (GW Rule 11.1).
    " ---------------------------------------------------------------
    /iwbep/cl_mgw_data_util=>filtering( EXPORTING it_select_options = it_filter_select_options
                                        CHANGING  ct_data           = et_entityset ).

    " ---------------------------------------------------------------
    " 4) INLINE COUNT - after filtering, before paging.
    "    Only when the client asked for it: per OData V2, __count must not
    "    appear unless $inlinecount=allpages was sent.
    " ---------------------------------------------------------------
    IF io_tech_request_context->has_inlinecount( ) = abap_true.
      es_response_context-inlinecount = lines( et_entityset ).
    ENDIF.

    " ---------------------------------------------------------------
    " 5) SORT - before paging, so paging cuts the sorted set.
    " ---------------------------------------------------------------
    /iwbep/cl_mgw_data_util=>orderby( EXPORTING it_order = it_order
                                      CHANGING  ct_data  = et_entityset ).

    " ---------------------------------------------------------------
    " 6) PAGE - $top / $skip last.
    " ---------------------------------------------------------------
    /iwbep/cl_mgw_data_util=>paging( EXPORTING is_paging = is_paging
                                     CHANGING  ct_data   = et_entityset ).

  ENDMETHOD.


*&---------------------------------------------------------------------
*& Example 3 - read through a remote-enabled function module
*&
*& Shows the supported way to turn $filter into ABAP ranges and to resolve
*& the destination from the service configuration (system alias) rather
*& than from a hard-coded map.
*&---------------------------------------------------------------------
  METHOD xxxset_get_entityset.

    CONSTANTS function_module TYPE tfdir-funcname VALUE 'ZSM_FM_READ_USER_DETAILS'.

    DATA user_details  TYPE zcl_zsm_mpc_ext=>tt_user_detail.
    DATA bapi_messages TYPE bapiret2_t.
    " MESSAGE in EXCEPTIONS needs a character-like field (c, n, d, t);
    " a string is rejected by the syntax check.
    DATA error_text    TYPE bapi_msg.
    DATA return_code   TYPE sy-subrc.
    DATA user_range    TYPE RANGE OF syuname.

    DATA(messages) = mo_context->get_message_container( ).

    " 1) $filter -> ranges. Pass the WHOLE range to the backend; reducing a
    "    multi-value filter to its first value silently drops the rest.
    DATA(request_filter) = io_tech_request_context->get_filter( ).

    LOOP AT request_filter->get_filter_select_options( ) ASSIGNING FIELD-SYMBOL(<select_option>).
      CASE <select_option>-property.
        WHEN 'UserName'.
          request_filter->convert_select_option(
            EXPORTING is_select_option             = <select_option>
            IMPORTING et_select_option             = user_range
                      ev_no_matching_values_found  = DATA(no_matching_values) ).

          " No match -> empty range -> every row. Return nothing instead
          " (GW Rule 7.3).
          IF no_matching_values = abap_true.
            RETURN.
          ENDIF.
      ENDCASE.
    ENDLOOP.

    " 2) $top / $skip are available from the request context even where the
    "    method signature carries no is_paging.
    DATA(paging) = VALUE /iwbep/s_mgw_paging( top  = io_tech_request_context->get_top( )
                                              skip = io_tech_request_context->get_skip( ) ).

    " 3) Resolve the destination configured for this service in
    "    /IWFND/MAINT_SERVICE. Initial or 'NONE' means embedded deployment
    "    (hub = backend), so call locally.
    "    VERSION-DEPENDENT: destination lookup.
    "    NOT A RELEASED API - verify in your system.
    "    /IWBEP/CL_SB_GEN_DPC_RT_UTIL (GW Rule 10.1).
    DATA(data_provider_facade) = /iwbep/if_mgw_conv_srv_runtime~get_dp_facade( ).
    DATA(rfc_destination)      = /iwbep/cl_sb_gen_dpc_rt_util=>get_rfc_destination( io_dp_facade = data_provider_facade ).

    " <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    IF rfc_destination IS INITIAL OR rfc_destination = 'NONE'.
      TRY.
          CALL FUNCTION function_module
            EXPORTING user_names    = user_range
            IMPORTING user_details  = user_details
            TABLES    bapi_messages = bapi_messages.

          return_code = sy-subrc.
        CATCH cx_root INTO DATA(unexpected_error).
          " The text is kept for the log in step 4, never for the
          " response (GW Rule 5.5).
          return_code = 1001.
          error_text  = unexpected_error->get_text( ).
      ENDTRY.
    ELSE.
      CALL FUNCTION function_module
        DESTINATION rfc_destination
        EXPORTING  user_names            = user_range
        IMPORTING  user_details          = user_details
        TABLES     bapi_messages         = bapi_messages
        EXCEPTIONS system_failure        = 1000 MESSAGE error_text
                   communication_failure = 1001 MESSAGE error_text
                   OTHERS                = 1002.

      return_code = sy-subrc.
    ENDIF.

    " 4) A communication/system failure is TECHNICAL (5xx-class), not a
    "    business rejection. Do not flatten it into a business exception,
    "    and do not put raw internal exception text into the response -
    "    it can disclose program, table and structure names.
    IF return_code <> 0.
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

    " 5) Business errors -> populate the container FIRST, then raise.
    "    Raising with an empty container gives the client a generic error
    "    and discards the real BAPI messages.
    IF line_exists( bapi_messages[ type = 'E' ] )
    OR line_exists( bapi_messages[ type = 'A' ] )
    OR line_exists( bapi_messages[ type = 'X' ] ).
      messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                        iv_add_to_response_header = abap_true ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    et_entityset = CORRESPONDING #( user_details ).

    " 6) Filter / count / sort / page - same order as example 2.
    "    VERSION-DEPENDENT: data utility.
    "    NOT A RELEASED API - verify in your system.
    /iwbep/cl_mgw_data_util=>filtering( EXPORTING it_select_options = it_filter_select_options
                                        CHANGING  ct_data           = et_entityset ).

    IF io_tech_request_context->has_inlinecount( ) = abap_true.
      es_response_context-inlinecount = lines( et_entityset ).
    ENDIF.

    /iwbep/cl_mgw_data_util=>orderby( EXPORTING it_order = it_order
                                      CHANGING  ct_data  = et_entityset ).

    /iwbep/cl_mgw_data_util=>paging( EXPORTING is_paging = paging
                                     CHANGING  ct_data   = et_entityset ).

  ENDMETHOD.


*&---------------------------------------------------------------------
*& Example 4 - $orderby with OData-property -> ABAP-field mapping
*&
*& $orderby is fully client-controlled. A property name taken straight
*& from the request and handed to a DYNAMIC SORT is a remotely triggerable
*& runtime error: SORT ... BY ('DOESNOTEXIST') dumps.
*&
*& Therefore: map through an EXPLICIT ALLOW-LIST and ignore anything that
*& is not in it. Never mutate the caller's it_order - it is an IMPORTING
*& parameter; work on a local copy.
*&---------------------------------------------------------------------
  METHOD xxxset_get_entityset.

    " Local types are named like variables, without a prefix
    " (ABAPGuide Rule 2.1).
    TYPES: BEGIN OF sort_mapping,
             property TYPE string,
             field    TYPE fieldname,
           END OF sort_mapping,
           sort_mappings TYPE HASHED TABLE OF sort_mapping WITH UNIQUE KEY property.

    " Explicit, auditable mapping: OData property -> ABAP component.
    " Anything not listed here is not sortable, by design.
    DATA(sort_map) = VALUE sort_mappings(
        ( property = 'OrderNumber' field = 'ORDER_NUMBER' )
        ( property = 'Material'    field = 'MATNR'        )
        ( property = 'CreatedOn'   field = 'ERDAT'        )
        ( property = 'CompanyCode' field = 'BUKRS'        ) ).

    DATA sort_order TYPE abap_sortorder_tab.

    " ... read your data into et_entityset here, then filter and count ...

    " Build the dynamic sort table from VALIDATED components only.
    LOOP AT it_order ASSIGNING FIELD-SYMBOL(<order_item>).
      DATA(sort_field) = VALUE fieldname( sort_map[ property = <order_item>-property ]-field OPTIONAL ).

      IF sort_field IS INITIAL.
        " Unknown / non-sortable property: ignore it.
        " Raising a business exception instead is equally defensible -
        " what matters is that it never reaches the dynamic SORT.
        CONTINUE.
      ENDIF.

      APPEND VALUE #( name       = sort_field
                      descending = xsdbool( <order_item>-order = 'desc' ) ) TO sort_order.
    ENDLOOP.

    IF sort_order IS NOT INITIAL.
      SORT et_entityset BY (sort_order).
    ENDIF.

    " ... then page ...

  ENDMETHOD.


*&---------------------------------------------------------------------
*& Example 5 - value help backed by a standard DDIC search help
*&
*& /IWBEP/IF_SB_GENDPC_SHLP_DATA~GET_SEARCH_HELP_VALUES( ) is the
*& SEGW-generated DPC's bridge to a DDIC search help, including its
*& search-help exit.
*&
*& AUTHORIZATION: PM02 is a STANDARD SAP search help over HR master data.
*& Exposing personnel numbers (and, depending on the search help, names)
*& through an OData entity set makes them reachable by anyone who can
*& reach the service. The search help does not carry your application's
*& HR authorization concept. Enforce it here, or do not expose this set.
*& The set also refuses a request without a PersonnelNumber filter and
*& caps the result (GW Rule 7.5).
*&---------------------------------------------------------------------
  METHOD personnelvhset_get_entityset.

    CONSTANTS search_help_name TYPE shlpname VALUE 'PM02'.
    " Always cap a value help. An uncapped F4 over HR master data can
    " return the entire dataset over HTTP.
    CONSTANTS max_hits         TYPE i        VALUE 200.

    DATA selection_options      TYPE ddshselops.
    DATA search_help_results    TYPE /iwbep/if_sb_gendpc_shlp_data=>tt_result_list.
    DATA search_help_message    TYPE bapiret2.
    DATA personnel_number_range TYPE RANGE OF pernr_d.

    " 1) $filter -> search-help selection options.
    "    One CASE per property; no nested loop over select_options - that
    "    would run the conversion and the APPEND once per range line and
    "    duplicate every entry.
    DATA(request_filter) = io_tech_request_context->get_filter( ).

    LOOP AT request_filter->get_filter_select_options( ) ASSIGNING FIELD-SYMBOL(<select_option>).
      CASE <select_option>-property.
        WHEN 'PersonnelNumber'.
          request_filter->convert_select_option(
            EXPORTING is_select_option             = <select_option>
            IMPORTING et_select_option             = personnel_number_range
                      ev_no_matching_values_found  = DATA(no_matching_values) ).

          " No match -> empty range -> every row (GW Rule 7.3).
          IF no_matching_values = abap_true.
            RETURN.
          ENDIF.

          LOOP AT personnel_number_range ASSIGNING FIELD-SYMBOL(<range_line>).
            APPEND VALUE #( sign      = <range_line>-sign
                            option    = <range_line>-option
                            low       = <range_line>-low
                            high      = <range_line>-high
                            shlpname  = search_help_name
                            shlpfield = 'PERNR' ) TO selection_options.
          ENDLOOP.
      ENDCASE.
    ENDLOOP.

    " 2) A value help over personal data needs a filter (GW Rule 7.5).
    "    Without one the search help would list the whole dataset.
    DATA(messages) = mo_context->get_message_container( ).

    IF selection_options IS INITIAL.
      " zsm_msg 018: A filter on &1 is required
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '018'
                             iv_msg_v1     = 'PersonnelNumber' ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " 3) Honour $top where the caller supplied one, never exceeding the cap.
    DATA(hit_limit) = COND i( WHEN io_tech_request_context->get_top( ) BETWEEN 1 AND max_hits
                              THEN io_tech_request_context->get_top( )
                              ELSE max_hits ).

    " 4) <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    "    Then run the search help.
    me->/iwbep/if_sb_gendpc_shlp_data~get_search_help_values(
      EXPORTING it_selopt      = selection_options
                iv_maxrows     = hit_limit
                iv_sort        = abap_true
                iv_shlp_name   = search_help_name
      IMPORTING es_message     = search_help_message
                et_return_list = search_help_results ).

    " 5) A failed search help must not look like an empty result.
    IF search_help_message-type CA 'EAX'.
      messages->add_messages_from_bapi(
          it_bapi_messages          = VALUE bapiret2_t( ( search_help_message ) )
          iv_add_to_response_header = abap_true ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " 6) Map the result list into entities.
    "
    "    VERSION-DEPENDENT: TT_RESULT_LIST layout. It is a FLAT list - one
    "    row per FIELD per RECORD - and the component that identifies the
    "    record position is release-specific. Check the type in SE11/SE24
    "    on your own system and group by that component, otherwise you get
    "    one entity per field instead of one entity per record.
    "
    "    The loop below maps a single-field result (PERNR only), which is
    "    correct without grouping. Extend it only after verifying the
    "    record-position component.
    LOOP AT search_help_results ASSIGNING FIELD-SYMBOL(<result_row>).
      CASE <result_row>-field_name.
        WHEN 'PERNR'.
          APPEND VALUE #( pernr = <result_row>-field_value ) TO et_entityset.
      ENDCASE.
    ENDLOOP.

    " 7) The count is the number of rows RETURNED, capped at max_hits -
    "    not a count on the database (GW Rule 11.3). A search help offers
    "    no separate count; tell the consumer that the count is capped, or
    "    do not offer $inlinecount on this set.
    IF io_tech_request_context->has_inlinecount( ) = abap_true.
      es_response_context-inlinecount = lines( et_entityset ).
    ENDIF.

  ENDMETHOD.


*&---------------------------------------------------------------------
*& Example 6 - manual $top / $skip paging
*&
*& Shown to make explicit what /IWBEP/CL_MGW_DATA_UTIL=>PAGING( ) does
*& internally. Prefer the utility (example 2) in real code.
*&
*& The classic bugs, all fixed here:
*&   - no $top sent  -> top = 0 -> "TO 0" returns NOTHING; the fix is
*&     the maximum page size, not "everything" (GW Rule 11.2)
*&   - $top above the maximum -> cut to the maximum page size
*&   - no $skip sent -> skip = 0 -> "FROM 0" is not a valid start row
*&     (LOOP AT ... FROM/TO are 1-based row numbers)
*&---------------------------------------------------------------------
  METHOD xxxset_get_entityset.

    " Maximum page size of this entity set (GW Rule 11.2).
    CONSTANTS max_page_size TYPE i VALUE 100.

    DATA all_entities TYPE STANDARD TABLE OF zcl_zsm_mpc=>ts_xxx WITH DEFAULT KEY.

    " ... read, filter, count and sort all_entities first ...

    DATA(rows_to_skip) = io_tech_request_context->get_skip( ).

    " No $top, or a $top above the maximum, means the maximum page size -
    " never "to the end" and never "nothing".
    DATA(page_size) = io_tech_request_context->get_top( ).
    IF page_size = 0 OR page_size > max_page_size.
      page_size = max_page_size.
    ENDIF.

    " First and last row to return (1-based).
    DATA(first_row) = rows_to_skip + 1.
    DATA(last_row)  = rows_to_skip + page_size.

    IF first_row > lines( all_entities ).
      " $skip beyond the end -> empty page, which is correct here.
      RETURN.
    ENDIF.

    IF last_row > lines( all_entities ).
      last_row = lines( all_entities ).
    ENDIF.

    LOOP AT all_entities ASSIGNING FIELD-SYMBOL(<source_entity>) FROM first_row TO last_row.
      APPEND CORRESPONDING #( <source_entity> ) TO et_entityset.
    ENDLOOP.

  ENDMETHOD.

*&---------------------------------------------------------------------
*& GET_ENTITYSET (media) - expose a $value stream URL per row
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& Independent reference method body. ZSM_SRV and the entity/property
*& names are placeholders for your own service.
*&
*& Pattern: a media entity's binary content lives at .../$value. Building
*& that URL server-side and returning it as a plain string property lets a
*& Fiori attachment list bind straight to it, instead of composing the URL
*& in the UI.
*&
*& AUTHORIZATION BOUNDARY
*& The URL returned here is only a pointer. Whoever calls it lands in
*& GET_STREAM, and THAT is where the business authorization for the
*& document content must be enforced - see GetStream.abap. Returning a URL
*& is not an access decision.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              activated, carrier zcl_zsm_dpc_7b_a
*&---------------------------------------------------------------------

  METHOD documentset_get_entityset.

    CONSTANTS service_root TYPE string VALUE '/sap/opu/odata/sap/ZSM_SRV'.

    " No TRY/CATCH: exceptions raised by super must reach the framework.
    " Swallowing them would return HTTP 200 with an empty collection and a
    " Fiori client would show "no data" instead of an error.
    super->documentset_get_entityset( EXPORTING iv_entity_name           = iv_entity_name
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

    " <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    "     Return only the documents this user may list; the URL itself
    "     is checked again in GET_STREAM.
    LOOP AT et_entityset ASSIGNING FIELD-SYMBOL(<document>).

      " Key values must be escaped before being interpolated into a URL.
      " An unescaped apostrophe breaks the OData key literal, and OData V2
      " additionally requires a literal ' inside a string key to be doubled.
      DATA(escaped_file_id) = escape( val    = replace( val  = CONV string( <document>-file_id )
                                                        sub  = `'`
                                                        with = `''`
                                                        occ  = 0 )
                                      format = cl_abap_format=>e_url_full ).

      DATA(escaped_document_key) = escape( val    = replace( val  = CONV string( <document>-document_key )
                                                             sub  = `'`
                                                             with = `''`
                                                             occ  = 0 )
                                           format = cl_abap_format=>e_url_full ).

      " Composite-key form. For a single-key entity set it would simply be
      "   |{ service_root }/DocumentSet('{ escaped_file_id }')/$value|
      <document>-url = |{ service_root }/DocumentSet(FileId='{ escaped_file_id }',DocumentKey='{ escaped_document_key }')/$value|.

    ENDLOOP.

  ENDMETHOD.

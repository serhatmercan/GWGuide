*&---------------------------------------------------------------------
*& CREATE_STREAM - upload a media resource
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& Independent reference method body. Types and FM
*& ZSM_FM_CREATE_DOCUMENT are placeholders for your own artefacts.
*&
*& Triggered by:  POST .../HeaderSet('0000000001')/HeaderToDocumentNav
*&                with a binary body, Content-Type: <mime>,
*&                Slug: <file name>
*& The POST creates a new document, so the request has no key of its own:
*& the business key is the key of the SOURCE entity in the URI.
*& Requires the entity type to be flagged as media in the model -
*& see DATA_MODEL/README.md.
*&
*& TRUST MODEL - THE IMPORTANT PART
*&   SOURCE KEY          comes from the REQUEST URI. It is the addressed
*&                       business key. Use THIS to decide what the upload
*&                       is attached to. Read it with
*&                       get_converted_source_keys( ) (GW Rule 4.4).
*&   IV_SLUG             is the client-supplied "Slug" HTTP HEADER. It is
*&                       metadata only - a suggested file name. It is
*&                       fully attacker-controllable.
*&   IS_MEDIA_RESOURCE   -value is the uploaded content, -mime_type the
*&                       client-declared content type. Also untrusted.
*&
*& Never derive a business key, an owner, or an authorization decision
*& from IV_SLUG or from the declared MIME type.
*&
*& AUTHORIZATION BOUNDARY
*& Gateway authenticates the caller and checks service access; it does not
*& authorize attaching a document to this business object. Enforce the
*& application's own authorization before storing. No authorization object
*& is invented in this repository.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              syntax-checked only (carrier zcl_zsm_dpc_7b_e;
*&              placeholders zsm_tt_document, zsm_e_header_key not
*&              created)
*&---------------------------------------------------------------------

  METHOD /iwbep/if_mgw_appl_srv_runtime~create_stream.

    CONSTANTS max_file_name_length TYPE i VALUE 128.
    " Maximum upload size in bytes (GW Rule 8.2); an example value.
    CONSTANTS max_upload_size      TYPE i VALUE 10485760.

    DATA new_documents    TYPE zsm_tt_document.
    DATA bapi_messages    TYPE bapiret2_t.
    DATA created_document TYPE zcl_zsm_mpc=>ts_document.

    DATA(messages) = mo_context->get_message_container( ).

    IF iv_entity_name <> 'Document'.
      " An unsupported stream target must not return an empty HTTP 201.
      " It is an operation the service does not offer: answer 501, as the
      " framework does (GW Rule 4.1).
      " zsm_msg 004: Operation &1 is not supported for entity &2
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '004'
                             iv_msg_v1     = 'CREATE_STREAM'
                             iv_msg_v2     = CONV #( iv_entity_name ) ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_tech_exception=>gcs_http_status_codes-not_implemented ).
    ENDIF.

    " ---------------------------------------------------------------
    " 1) BUSINESS KEY - from the URI, never from the Slug header.
    "    The source key of the navigation, in the INTERNAL format with
    "    the conversion exit applied (GW Rule 4.4). get_converted_keys( )
    "    returns nothing here: the target of the POST has no key yet.
    "    VERSION-DEPENDENT: get_converted_source_keys( ). Check the
    "    interface of io_tech_request_context in your system.
    " ---------------------------------------------------------------
    DATA source_keys TYPE zcl_zsm_mpc=>ts_header.

    io_tech_request_context->get_converted_source_keys( IMPORTING es_key_values = source_keys ).

    DATA(header_key) = CONV zsm_e_header_key( source_keys-key ).

    IF header_key IS INITIAL.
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
    "    For header_key: may this user attach a document to it?
    " ---------------------------------------------------------------

    " ---------------------------------------------------------------
    " 3) FILE NAME - client-supplied metadata, so validate it.
    "    Strip anything that could be interpreted as a path, and anything
    "    that could break a later HTTP header (CR/LF), then bound the
    "    length. The name is persisted and is echoed back in a
    "    Content-Disposition header by GET_STREAM.
    " ---------------------------------------------------------------
    DATA(upload_file_name) = CONV string( iv_slug ).

    REPLACE ALL OCCURRENCES OF REGEX `[\\/:*?"<>|\r\n\t]` IN upload_file_name WITH ``.
    REPLACE ALL OCCURRENCES OF `..`                       IN upload_file_name WITH ``.

    CONDENSE upload_file_name.

    IF upload_file_name IS INITIAL.
      upload_file_name = |upload_{ header_key }|.
    ENDIF.

    IF strlen( upload_file_name ) > max_file_name_length.
      upload_file_name = upload_file_name(max_file_name_length).
    ENDIF.

    " File extension, for information only. It is derived from a
    " client-supplied name and must NOT be treated as proof of content
    " type - validate the actual content in the storage layer if the
    " distinction matters.
    DATA(upload_file_type) = COND string(
        WHEN upload_file_name CA '.'
        THEN substring_after( val = upload_file_name sub = '.' occ = -1 )
        ELSE `` ).

    " ---------------------------------------------------------------
    " 4) CONTENT and MIME type.
    "    The declared MIME type is client-supplied. Restrict it to what
    "    the application actually accepts; the list below is an example -
    "    adapt it. The size is bounded by max_upload_size (GW Rule 8.2).
    " ---------------------------------------------------------------
    DATA(content_type) = CONV string( is_media_resource-mime_type ).
    DATA(content)      = is_media_resource-value.

    IF content IS INITIAL.
      " zsm_msg 007: The uploaded file is empty
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '007' ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    IF xstrlen( content ) > max_upload_size.
      " zsm_msg 017: The file exceeds the maximum size of &1
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '017'
                             iv_msg_v1     = CONV #( |{ max_upload_size } bytes| ) ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    DATA(allowed_mime_types) = VALUE string_table( ( `application/pdf` )
                                                   ( `image/png`       )
                                                   ( `image/jpeg`      ) ).

    IF NOT line_exists( allowed_mime_types[ table_line = content_type ] ).
      " zsm_msg 008: Content type &1 is not accepted
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '008'
                             iv_msg_v1     = CONV #( content_type ) ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-unsupported_media_type ).
    ENDIF.

    " ---------------------------------------------------------------
    " 5) Store.
    " ---------------------------------------------------------------
    APPEND VALUE #( key          = header_key
                    file_name    = upload_file_name
                    file_type    = upload_file_type
                    file_content = content
                    mime_type    = content_type ) TO new_documents.

    CALL FUNCTION 'ZSM_FM_CREATE_DOCUMENT'
      EXPORTING documents        = new_documents
      IMPORTING created_document = created_document " created document, incl. its id
      TABLES    bapi_messages    = bapi_messages.

    IF bapi_messages IS NOT INITIAL.
      me->/iwbep/if_sb_dpc_comm_services~rfc_save_log( iv_entity_type = iv_entity_name
                                                       it_key_tab     = it_key_tab
                                                       it_return      = bapi_messages ).
    ENDIF.

    messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                      iv_add_to_response_header = abap_true ).

    " ---------------------------------------------------------------
    " 6) A failed upload must NOT return HTTP 201.
    "    Raising is the only way the client learns it failed - a bare
    "    RETURN here would report success. Messages are already in the
    "    container, so they travel with the exception.
    "
    "    Do not push error details into bespoke HTTP headers: the message
    "    container plus the sap-message header is the supported channel,
    "    and unescaped message text in a header is a header-injection risk.
    " ---------------------------------------------------------------
    IF line_exists( bapi_messages[ type = 'E' ] )
    OR line_exists( bapi_messages[ type = 'A' ] )
    OR line_exists( bapi_messages[ type = 'X' ] ).
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " ---------------------------------------------------------------
    " 7) Return the CREATED entity so the client learns the document id.
    " ---------------------------------------------------------------
    copy_data_to_ref( EXPORTING is_data = created_document
                      CHANGING  cr_data = er_entity ).

  ENDMETHOD.

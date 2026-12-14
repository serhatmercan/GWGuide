*&---------------------------------------------------------------------
*& CHANGESET_BEGIN / CHANGESET_PROCESS / CHANGESET_END
*& - several creates in one $batch changeset, processed together
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& SKELETON EXAMPLE. Three method bodies of ONE zcl_zsm_dpc_ext that
*& belong together. Types zsm_tt_header and the FM ZSM_FM_CREATE_HEADERS
*& are placeholders for your own artefacts.
*&
*& What it does: a changeset that holds only creates of HeaderSet is
*& accepted with several operations and processed in defer mode - all
*& payloads are read and checked first, then one business call writes
*& them. Every other changeset keeps the framework's default: one
*& operation per changeset (GW Rule 6.2).
*&
*& VERSION-DEPENDENT: defer mode. CHANGESET_PROCESS and CV_DEFER_MODE
*& are documented from SAP Gateway 2.0 SP 09 onwards (GW Rules 6.2,
*& 9.2). Check the documentation of your release.
*&
*& AUTHORIZATION BOUNDARY
*& Gateway authenticates the caller and checks service access; it does
*& not authorize the business operation. The application's own check
*& belongs before the business call. No authorization object is
*& invented in this repository.
*&
*& TRANSACTION (SAP LUW)
*& None of the three methods commits. After CHANGESET_END the framework
*& issues COMMIT WORK, or ROLLBACK WORK if an operation of the changeset
*& failed (GW Rules 6.1, 6.2). See BATCH/README.md, "Changesets and the
*& SAP LUW".
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              syntax-checked only (carrier zcl_zsm_dpc_changeset;
*&              placeholder zsm_tt_header not created)
*&---------------------------------------------------------------------

*&---------------------------------------------------------------------
*& CHANGESET_BEGIN - decide whether this changeset can run as one unit
*&---------------------------------------------------------------------
  METHOD /iwbep/if_mgw_appl_srv_runtime~changeset_begin.

    " ---------------------------------------------------------------
    " 1) Accept several operations ONLY for the combination this
    "    provider can process as one unit: creates of HeaderSet.
    "    entity_set holds the technical (ABAP) name of the set.
    "    For any other changeset, keep the default: it rejects a
    "    changeset with more than one operation and switches defer
    "    mode off (GW Rule 6.2).
    " ---------------------------------------------------------------
    LOOP AT it_operation_info INTO DATA(operation).
      IF operation-entity_set     <> 'HeaderSet'
      OR operation-operation_type <> /iwbep/if_mgw_appl_types=>gcs_operation_type-create_entity.
        super->/iwbep/if_mgw_appl_srv_runtime~changeset_begin(
          EXPORTING it_operation_info = it_operation_info
          CHANGING  cv_defer_mode     = cv_defer_mode ).
        RETURN.
      ENDIF.
    ENDLOOP.

    " ---------------------------------------------------------------
    " 2) Same update-task setting as the default (GW Rule 6.2), then
    "    defer mode ON: the framework passes all operations of the
    "    changeset to CHANGESET_PROCESS instead of calling
    "    CREATE_ENTITY once per operation. Switch it on only because
    "    CHANGESET_PROCESS is redefined below (GW Rule 9.2).
    "    VERSION-DEPENDENT: defer mode.
    " ---------------------------------------------------------------
    SET UPDATE TASK LOCAL.

    cv_defer_mode = abap_true.

  ENDMETHOD.


*&---------------------------------------------------------------------
*& CHANGESET_PROCESS - read and check all operations, then write once
*&---------------------------------------------------------------------
  METHOD /iwbep/if_mgw_appl_srv_runtime~changeset_process.

    DATA headers       TYPE STANDARD TABLE OF zcl_zsm_mpc=>ts_header WITH DEFAULT KEY.
    DATA flat_headers  TYPE zsm_tt_header.
    DATA bapi_messages TYPE bapiret2_t.
    DATA has_error     TYPE abap_bool.

    DATA(messages) = mo_context->get_message_container( ).

    " ---------------------------------------------------------------
    " 1) Read EVERY operation's payload before anything is written.
    "    CHANGESET_BEGIN let only creates of HeaderSet into defer mode;
    "    the type check is a guard, not the routing.
    " ---------------------------------------------------------------
    LOOP AT it_changeset_request INTO DATA(request).

      IF request-operation_type <> /iwbep/if_mgw_appl_types=>gcs_operation_type-create_entity.
        " zsm_msg 004: Operation &1 is not supported for entity &2
        messages->add_message( iv_msg_type   = 'E'
                               iv_msg_id     = 'ZSM_MSG'
                               iv_msg_number = '004'
                               iv_msg_v1     = CONV #( request-operation_type )
                               iv_msg_v2     = 'Header' ).

        RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                                message_container = messages
                                http_status_code  = /iwbep/cx_mgw_tech_exception=>gcs_http_status_codes-not_implemented ).
      ENDIF.

      DATA(header) = VALUE zcl_zsm_mpc=>ts_header( ).

      TRY.
          request-entry_provider->read_entry_data( IMPORTING es_data = header ).
        CATCH /iwbep/cx_mgw_tech_exception.
          " Not passed as previous: its text would reach the response
          " (GW Rule 5.5).
          " zsm_msg 003: Request payload could not be read
          messages->add_message( iv_msg_type   = 'E'
                                 iv_msg_id     = 'ZSM_MSG'
                                 iv_msg_number = '003' ).

          RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                                  message_container = messages
                                  http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
      ENDTRY.

      " -------------------------------------------------------------
      " 2) Check the operation; collect every finding (GW Rule 6.3).
      " -------------------------------------------------------------
      IF header-value IS INITIAL.
        " zsm_msg 016: Field &1 is missing in &2, row &3
        messages->add_message( iv_msg_type   = 'E'
                               iv_msg_id     = 'ZSM_MSG'
                               iv_msg_number = '016'
                               iv_msg_v1     = 'Value'
                               iv_msg_v2     = 'HeaderSet'
                               iv_msg_v3     = CONV #( |{ request-operation_no }| ) ).
        has_error = abap_true.
      ENDIF.

      APPEND header TO headers.
    ENDLOOP.

    IF has_error = abap_true.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " ---------------------------------------------------------------
    " 3) <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    "    Then ONE business call for all operations. The business API
    "    returns the created rows, with their keys, in request order.
    " ---------------------------------------------------------------
    flat_headers = CORRESPONDING #( headers ).

    CALL FUNCTION 'ZSM_FM_CREATE_HEADERS'
      TABLES headers       = flat_headers
             bapi_messages = bapi_messages.

    " <-- WRITE bapi_messages TO THE APPLICATION LOG HERE.

    " ---------------------------------------------------------------
    " 4) SUCCESS DECISION - E, A and X mean failure (GW Rule 5.4).
    "    The exception fails the whole changeset; the framework then
    "    rolls it back instead of committing (GW Rule 6.2).
    " ---------------------------------------------------------------
    messages->add_messages_from_bapi( it_bapi_messages = bapi_messages ).

    IF line_exists( bapi_messages[ type = 'E' ] )
    OR line_exists( bapi_messages[ type = 'A' ] )
    OR line_exists( bapi_messages[ type = 'X' ] ).
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " ---------------------------------------------------------------
    " 5) ONE response per operation, keyed by operation_no. Do not
    "    call set_header( ) or set_etag( ) here: in defer mode they
    "    are not allowed (GW Rule 9.2).
    " ---------------------------------------------------------------
    LOOP AT it_changeset_request INTO request.
      DATA(response) = VALUE /iwbep/if_mgw_appl_types=>ty_s_changeset_response(
                               operation_no = request-operation_no ).

      DATA(created_header) = CORRESPONDING zcl_zsm_mpc=>ts_header( flat_headers[ sy-tabix ] ).

      copy_data_to_ref( EXPORTING is_data = created_header
                        CHANGING  cr_data = response-entity_data ).

      INSERT response INTO TABLE ct_changeset_response.
    ENDLOOP.

    " No commit here (GW Rule 6.1).

  ENDMETHOD.


*&---------------------------------------------------------------------
*& CHANGESET_END - the end of the unit, still without a commit
*&---------------------------------------------------------------------
  METHOD /iwbep/if_mgw_appl_srv_runtime~changeset_end.

    " No COMMIT WORK and no ROLLBACK WORK here. After this method the
    " framework commits the changeset, or rolls it back if one of its
    " operations failed (GW Rules 6.1, 6.2). The default is empty;
    " redefine it only for work at the end of the changeset, and keep
    " no request state in attributes for a later changeset of the same
    " $batch (GW Rule 9.1).

  ENDMETHOD.

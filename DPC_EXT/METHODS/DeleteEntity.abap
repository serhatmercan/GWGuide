*&---------------------------------------------------------------------
*& DELETE_ENTITY - DELETE on a single entity
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& Independent reference method body. zsm_t_material is a placeholder
*& for your own custom table.
*&
*& AUTHORIZATION BOUNDARY - READ THIS BEFORE COPYING THE DELETE
*& This example demonstrates Gateway plumbing only. SAP Gateway
*& authenticated the caller and checked that the user may reach the
*& SERVICE; it did NOT decide whether that user may delete THIS business
*& object. Production code must enforce the business authorization
*& appropriate to the application before executing the write. This
*& repository deliberately does not invent an authorization object,
*& because the correct one is application-specific.
*&
*& TRANSACTION (SAP LUW)
*& No COMMIT WORK here, by rule. The framework commits a standalone
*& request after this method returns without an exception, and a
*& changeset after CHANGESET_END (GW Rules 6.1, 6.3). Inside a changeset
*& with several operations a commit here would break its atomicity (see
*& BATCH/README.md). Run every check before the DELETE: a request that
*& fails after it is not rolled back by the framework (GW Rule 6.3).
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              syntax-checked only (carrier zcl_zsm_dpc_delete_entity;
*&              placeholder table zsm_t_material not created)
*&---------------------------------------------------------------------

  METHOD xxxset_delete_entity.

    " ---------------------------------------------------------------
    " 1) Key extraction (GW Rule 4.4).
    "    get_converted_keys( ) fills the generated key structure in the
    "    INTERNAL format - the conversion exit is already applied, so the
    "    value can go straight into the WHERE clause. The key is still
    "    untrusted input: check it, then check authorization (step 2).
    " ---------------------------------------------------------------
    DATA keys TYPE zcl_zsm_mpc=>ts_xxx.

    io_tech_request_context->get_converted_keys( IMPORTING es_key_values = keys ).

    DATA(messages) = mo_context->get_message_container( ).

    IF keys-material IS INITIAL.
      " zsm_msg 002: Key &1 is missing in the request
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '002'
                             iv_msg_v1     = 'Material' ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDIF.

    " ---------------------------------------------------------------
    " 2) <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    "        An OData DELETE reaching this line means only that the caller
    "        is authenticated and may call the service.
    " ---------------------------------------------------------------

    " ---------------------------------------------------------------
    " 3) Delete.
    "    Supply the COMPLETE key of the table. If zsm_t_material has a
    "    composite key, a WHERE clause on one field deletes every matching
    "    row - an OData DELETE must affect exactly the addressed entity.
    " ---------------------------------------------------------------
    DELETE FROM zsm_t_material WHERE material = @keys-material.

    " ---------------------------------------------------------------
    " 4) Not found.
    "    OData V2 expects 404 for a DELETE on a non-existent resource.
    "    Without this check, deleting the same key twice succeeds twice.
    "    Raise a business exception that names the key, with an explicit
    "    404: the business exception has no default HTTP status (GW Rules
    "    4.5, 5.1).
    " ---------------------------------------------------------------
    IF sy-subrc <> 0.
      " zsm_msg 001: Entry with key &1 not found
      messages->add_message( iv_msg_type   = 'E'
                             iv_msg_id     = 'ZSM_MSG'
                             iv_msg_number = '001'
                             iv_msg_v1     = CONV #( keys-material ) ).

      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              message_container = messages
                              http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-not_found ).
    ENDIF.

  ENDMETHOD.

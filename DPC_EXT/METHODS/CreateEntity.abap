*&---------------------------------------------------------------------
*& CREATE_ENTITY - POST on an entity set
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& SKELETON EXAMPLE. It demonstrates the Gateway plumbing of a create:
*& reading the request payload, returning the created entity, and
*& propagating BAPI messages. It performs NO persistence - no INSERT, no
*& BAPI call - and therefore owns no transaction.
*&
*& For a complete create through a function module see
*& CreateDeepEntity.abap; for the remote-call variant see UpdateEntity.abap.
*& The method issues no commit: the framework commits the request (GW
*& Rules 6.1, 6.3).
*&
*& AUTHORIZATION BOUNDARY
*& Gateway authenticates the caller and checks service access; it does not
*& authorize the business operation. Add the application's own
*& authorization check before any persistence. No authorization object is
*& invented in this repository.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              activated, carrier zcl_zsm_dpc_7b_a
*&---------------------------------------------------------------------

  METHOD headerset_create_entity.

    DATA entity        LIKE er_entity.
    DATA bapi_messages TYPE bapiret2_t.

    DATA(messages) = mo_context->get_message_container( ).

    " ---------------------------------------------------------------
    " 1) Read the request payload.
    "    read_entry_data( ) is the only supported way to get the POST body
    "    in CREATE_ENTITY. A malformed payload is a client error: raise,
    "    do not fall through and report success.
    " ---------------------------------------------------------------
    TRY.
        io_data_provider->read_entry_data( IMPORTING es_data = entity ).
      CATCH /iwbep/cx_mgw_tech_exception.
        " add_message( ) takes the message CLASS in iv_msg_id and the
        " number in iv_msg_number (GW Rule 5.3). Free text in iv_msg_id is
        " cut to the field length and produces a meaningless message.
        " The framework's exception is not passed as previous: its text
        " would reach the error details of the response (GW Rule 5.5).
        " zsm_msg 003: Request payload could not be read
        messages->add_message( iv_msg_type   = 'E'
                               iv_msg_id     = 'ZSM_MSG'
                               iv_msg_number = '003' ).

        RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                                message_container = messages
                                http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
    ENDTRY.

    " ---------------------------------------------------------------
    " 2) <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
    "    <-- perform the actual create here (BAPI / RFC / INSERT).
    "        Then:
    "          - add the messages to the container
    "          - on E / A / X: raise (GW Rule 5.4)
    "          - never commit: the framework commits the request (GW
    "            Rules 6.1, 6.3)
    " ---------------------------------------------------------------

    " ---------------------------------------------------------------
    " 3) Return the CREATED entity.
    "    A real read-after-create re-reads the persisted record so the
    "    client receives the server-assigned key; echoing the request
    "    payload (as done here, because nothing was persisted) does not
    "    give the client a usable key.
    " ---------------------------------------------------------------
    er_entity = entity.

    " ---------------------------------------------------------------
    " 4) Propagate business messages, if the create produced any.
    "    Only add bapi_messages when it actually holds messages -
    "    appending an empty BAPIRET2 line emits a blank sap-message header
    "    entry that Fiori clients will try to display.
    " ---------------------------------------------------------------
    IF bapi_messages IS NOT INITIAL.
      messages->add_messages_from_bapi( it_bapi_messages          = bapi_messages
                                        iv_add_to_response_header = abap_true ).
    ENDIF.

  ENDMETHOD.

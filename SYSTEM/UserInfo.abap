*&---------------------------------------------------------------------
*& Request context - user identity and request metadata
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& STATEMENT FRAGMENTS for use inside a DPC_EXT method.
*&
*& THE RULE
*&   Authenticated identity  ->  SY-UNAME
*&   Request headers         ->  DIAGNOSTIC METADATA ONLY
*&
*& SY-UNAME is the authenticated ABAP session user. Gateway has already
*& authenticated the caller (SSO / SAML / OAuth / basic). In the hub
*& system SY-UNAME is that user. In a hub deployment the backend sees
*& the same user only through a trusted RFC destination; behind a
*& technical-user destination it sees the technical user (see
*& DESTINATION/README.md, GW Rule 10.2).
*&
*& HTTP request headers are supplied by the CLIENT. Unless a trusted
*& intermediary strips and re-sets a header, its value is
*& attacker-controllable. Using a header to decide who the caller is - for
*& an authorization check, an ownership test, or a "changed by" audit
*& field - is an authentication bypass.
*&
*& Read headers for correlation, tracing and diagnostics. Never for
*& identity or authorization.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              activated, carrier zcl_zsm_dpc_7b_c (live sections
*&              1, 2 and 4 in a xxxset_get_entity redefinition)
*&---------------------------------------------------------------------


" ---------------------------------------------------------------------
" 1) AUTHENTICATED USER - use this for anything security-relevant
" ---------------------------------------------------------------------
DATA(current_user) = sy-uname.

" Examples of correct use:
"   - stamping a "created by" / "changed by" field
"   - an AUTHORITY-CHECK on the acting user
"   - reading the user's own personalisation or worklist
"   - logging who triggered a business operation


" ---------------------------------------------------------------------
" 2) REQUEST METADATA - diagnostics only, never identity
"
" NOT A RELEASED API - verify in your system. /IWBEP/CL_MGW_REQUEST is a
" concrete framework class. Down-casting to it can break on upgrade, and
" ?= raises CX_SY_MOVE_CAST_ERROR if the runtime ever supplies a
" different implementation.
" ---------------------------------------------------------------------
DATA request TYPE REF TO /iwbep/cl_mgw_request.

TRY.
    request ?= io_tech_request_context.

    DATA(request_details) = request->get_request_details( ).

    " Session / correlation identifier - useful for tracing one request
    " across the hub and the backend.
    DATA(session_id) = VALUE string(
        request_details-technical_request-request_header[ name = 'jsessionid' ]-value OPTIONAL ).

    " A caller-supplied user name. It is NOT proof of identity - it is a
    " claim made by the client. Treat it as an untrusted hint only: log it
    " if useful, and never branch business logic on it.
    DATA(claimed_user_from_header) = VALUE string(
        request_details-technical_request-request_header[ name = 'request_user' ]-value OPTIONAL ).

    " The same name may also appear among the context parameters, depending
    " on the caller and the deployment. Same rule: untrusted.
    DATA(claimed_user_from_context) = VALUE string(
        request_details-context_params[ name = 'request_user' ]-value OPTIONAL ).

  CATCH cx_sy_move_cast_error.
    " The runtime supplied a different implementation - fall back to what
    " is guaranteed.
    CLEAR: session_id, claimed_user_from_header, claimed_user_from_context.
ENDTRY.

" Do not log a session identifier into a long-lived application log:
" a session id is a credential for the duration of the session.


" ---------------------------------------------------------------------
" 3) Counter-example
" ---------------------------------------------------------------------
" WRONG - DO NOT COPY.
" Deciding what the request may do based on a client-supplied header:
*    DATA(claimed_user_name) = VALUE xubname(
*        request_details-technical_request-request_header[ name = 'request_user' ]-value OPTIONAL ).
*
*    SELECT ... WHERE created_by = @claimed_user_name ... " <- caller picks the data
*    AUTHORITY-CHECK ... ID 'UNAME' FIELD claimed_user_name. " <- caller picks the identity

" RIGHT - the authenticated session user:
*    SELECT ... WHERE created_by = @sy-uname ...


" ---------------------------------------------------------------------
" 4) Other useful session values
" ---------------------------------------------------------------------
DATA(logon_client)   = sy-mandt.   " logon client
DATA(logon_language) = sy-langu.   " logon language - drives text-table reads
DATA(current_date)   = sy-datum.
DATA(current_time)   = sy-uzeit.

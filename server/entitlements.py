"""Store credentials belong on the relay. Both stores grant the same host capability."""
import json
import os
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import urlopen


def steam_request(method, **params):
    url = "https://partner.steam-api.com/" + method + "/?" + urlencode(params)
    with urlopen(url, timeout=8) as response:
        return json.load(response)


def owns_full_game(proof):
    if not isinstance(proof, dict):
        return False
    if proof.get("store") == "steam":
        key = os.environ["CAPY_STEAM_PUBLISHER_KEY"]
        ticket = proof.get("ticket", "")
        if not isinstance(ticket, str) or not 16 <= len(ticket) <= 8192:
            return False
        identity = steam_request("ISteamUserAuth/AuthenticateUserTicket/v1",
                                 key=key, appid=os.environ["CAPY_STEAM_APP_ID"],
                                 ticket=ticket, identity="capy-city-coop")["response"]["params"]
        if identity.get("result") != "OK":
            return False
        result = steam_request("ISteamUser/CheckAppOwnership/v2", key=key,
                               steamid=identity["steamid"], appid=os.environ["CAPY_STEAM_FULL_DLC"])
        return result["appownership"].get("ownsapp") is True
    if proof.get("store") == "apple":
        from appstoreserverlibrary.api_client import AppStoreServerAPIClient
        from appstoreserverlibrary.models.Environment import Environment
        from appstoreserverlibrary.signed_data_verifier import SignedDataVerifier
        env = Environment(os.environ.get("CAPY_APPLE_ENVIRONMENT", "Production"))
        bundle = os.environ["CAPY_APPLE_BUNDLE_ID"]
        roots = [p.read_bytes() for p in Path(os.environ["CAPY_APPLE_ROOT_CERTS"]).glob("*.cer")]
        verifier = SignedDataVerifier(roots, True, env, bundle, int(os.environ["CAPY_APPLE_APP_ID"]))
        txn = verifier.verify_and_decode_signed_transaction(proof["transaction"])
        if txn.productId != os.environ["CAPY_APPLE_FULL_PRODUCT"] or txn.revocationDate is not None:
            return False
        client = AppStoreServerAPIClient(Path(os.environ["CAPY_APPLE_SIGNING_KEY"]).read_bytes(),
                                         os.environ["CAPY_APPLE_KEY_ID"], os.environ["CAPY_APPLE_ISSUER"],
                                         bundle, env)
        current = client.get_transaction_info(txn.transactionId)
        verified = verifier.verify_and_decode_signed_transaction(current.signedTransactionInfo)
        return verified.productId == txn.productId and verified.revocationDate is None
    return False

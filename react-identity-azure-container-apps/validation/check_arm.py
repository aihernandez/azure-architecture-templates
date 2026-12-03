"""Check the starter's ingress, publication and private SQL DNS contract in compiled ARM."""

import argparse
import json
from pathlib import Path


def main() -> None:
    """Read a Bicep build artifact and fail on contract drift."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("template", type=Path)
    args = parser.parse_args()
    template = json.loads(args.template.read_text(encoding="utf-8-sig"))

    data = template["resources"]["data"]["properties"]["template"]
    sql_target = next(
        target for target in data["variables"]["targets"] if target["group"] == "sqlServer"
    )
    sql_zone_expression = "[format('privatelink{0}', environment().suffixes.sqlServerHostname)]"
    assert sql_target["zone"] == sql_zone_expression, (
        "The Azure SQL DNS suffix already starts with a dot"
    )

    apps = template["resources"]["apps"]["properties"]["template"]
    routes = template["resources"]["routes"]["properties"]["template"]
    web, api = routes["variables"]["destinations"]
    assert web["paths"] == ["/*"], "Web must serve SPA deep links"
    assert api["paths"] == ["/api", "/api/*"], "Both API route patterns are required"

    route = next(
        resource
        for resource in routes["resources"]
        if resource["type"] == "Microsoft.Cdn/profiles/afdEndpoints/routes"
    )["properties"]
    assert "originPath" not in route, "The edge must preserve the /api prefix"
    assert "cacheConfiguration" not in route, "API responses must not be cached"
    assert "ruleSets" not in route, "A route rule could rewrite or cache API traffic"
    assert route["forwardingProtocol"] == "HttpsOnly", "Origin TLS is required"
    assert route["enabledState"] == "[if(parameters('enablePublicTraffic'), 'Enabled', 'Disabled')]"

    assert (
        template["variables"]["enablePublicTraffic"] == "[equals(parameters('phase'), 'publish')]"
    )
    assert apps["variables"]["ingress"]["targetPort"] == 8080, "Both images expose port 8080"
    assert apps["resources"]["environment"]["properties"]["publicNetworkAccess"] == "Disabled"
    assert template["parameters"]["apiMinReplicas"]["minValue"] == 1, (
        "The outbox cannot scale to zero"
    )
    assert template["parameters"]["namePrefix"]["maxLength"] == 9, (
        "Storage and Vault names fit 24 characters"
    )
    print("ARM private SQL DNS, ingress, publication and minimum API replicas match the starter contract.")


if __name__ == "__main__":
    main()

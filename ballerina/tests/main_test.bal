import ballerina/test;
import ballerina/http;

final http:Client clientEP = check new ("http://localhost:9090/api/v1");

# Test the public health check endpoint
@test:Config {}
function testHealthEndpoint() returns error? {
    string response = check clientEP->/health;
    test:assertEquals(response, "MediLink API Hub is up and running with local database support!");
}

# Test the public system snapshot endpoint
@test:Config {}
function testSnapshotEndpoint() returns error? {
    json response = check clientEP->/snapshot;
    test:assertTrue(response.patients is json[]);
    test:assertTrue(response.labs is json[]);
    test:assertTrue(response.pharmacy is json[]);
}

# Test that requesting a secured endpoint without credentials fails with 401
@test:Config {}
function testUnauthenticatedRequest() returns error? {
    http:Client securedClient = check new ("http://localhost:9090/api/v1/hub");
    var response = securedClient->/patients;
    if response is http:ClientRequestError {
        test:assertEquals(response.detail().statusCode, 401);
    } else {
        test:assertFail("Expected a 401 Unauthorized response");
    }
}

# Test that requesting a secured endpoint with an invalid token fails with 403
@test:Config {}
function testInvalidTokenRequest() returns error? {
    http:Client securedClient = check new ("http://localhost:9090/api/v1/hub");
    var response = securedClient->/patients(headers = {"Authorization": "Bearer bad-token"});
    if response is http:ClientRequestError {
        test:assertEquals(response.detail().statusCode, 403);
    } else {
        test:assertFail("Expected a 403 Forbidden response");
    }
}

# Test that requesting a secured endpoint with the valid token succeeds
@test:Config {}
function testAuthenticatedRequest() returns error? {
    http:Client securedClient = check new ("http://localhost:9090/api/v1/hub");
    json response = check securedClient->/patients(headers = {"Authorization": "Bearer medilink-jwt-token-example-12345"});
    test:assertTrue(response is json[]);
    json[] patients = <json[]>response;
    test:assertTrue(patients.length() > 0);
}

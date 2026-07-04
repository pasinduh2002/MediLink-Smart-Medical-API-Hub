import ballerina/http;
import ballerina/log;

listener http:Listener ep = new (9090); // Port 9090 = Centralized hub

public service /api on ep {
    resource function get health() returns string {
        return "MediLink API Hub is up and running with local database support!";
    }

    resource function get snapshot(http:Caller caller, http:Request req) returns error? {
        log:printInfo("Request received for full system snapshot");
        check caller->respond(getSystemSnapshot());
    }

    // Patient data from the shared database layer
    resource function get hub/patients(http:Caller caller, http:Request req) returns error? {
        log:printInfo("Request received for patient data");
        check caller->respond(getPatients());
    }

    // Lab data from the shared database layer
    resource function get hub/labs(http:Caller caller, http:Request req) returns error? {
        log:printInfo("Request received for lab data");
        check caller->respond(getLabReports());
    }

    // Pharmacy data from the shared database layer
    resource function get hub/pharmacy(http:Caller caller, http:Request req) returns error? {
        log:printInfo("Request received for pharmacy data");
        check caller->respond(getMedicines());
    }
}

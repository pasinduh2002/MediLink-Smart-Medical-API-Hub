import ballerina/http;
import pasinduw/medilink.database;
import pasinduw/medilink.utils;

service /labs on new http:Listener(9092) {

    # Retrieves all diagnostic reports in FHIR format.
    # + return - Array of FHIRDiagnosticReport records
    resource function get .() returns database:FHIRDiagnosticReport[] {
        utils:logInfo("Microservice [Lab] on port 9092 received request for all reports");
        return database:getLabReports();
    }

    # Retrieves a specific diagnostic report by ID in FHIR format.
    # + id - DiagnosticReport ID
    # + return - FHIRDiagnosticReport record or 404 Not Found error
    resource function get [string id]() returns database:FHIRDiagnosticReport|http:NotFound {
        utils:logInfo("Microservice [Lab] on port 9092 received request for report ID: " + id);
        database:FHIRDiagnosticReport? report = database:getLabReportById(id);
        if report is database:FHIRDiagnosticReport {
            return report;
        }
        utils:logError("Lab report ID " + id + " not found");
        return <http:NotFound>{};
    }
}

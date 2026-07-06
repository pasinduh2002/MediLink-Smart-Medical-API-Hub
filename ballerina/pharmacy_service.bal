import ballerina/http;
import pasinduw/medilink.database;
import pasinduw/medilink.utils;

service /pharmacy on new http:Listener(9093) {

    # Retrieves all medication requests in FHIR format.
    # + return - Array of FHIRMedicationRequest records
    resource function get .() returns database:FHIRMedicationRequest[] {
        utils:logInfo("Microservice [Pharmacy] on port 9093 received request for all records");
        return database:getMedicines();
    }

    # Retrieves a specific medication request by ID in FHIR format.
    # + id - MedicationRequest ID
    # + return - FHIRMedicationRequest record or 404 Not Found error
    resource function get [string id]() returns database:FHIRMedicationRequest|http:NotFound {
        utils:logInfo("Microservice [Pharmacy] on port 9093 received request for record ID: " + id);
        database:FHIRMedicationRequest? request = database:getMedicineById(id);
        if request is database:FHIRMedicationRequest {
            return request;
        }
        utils:logError("Medication request ID " + id + " not found");
        return <http:NotFound>{};
    }
}

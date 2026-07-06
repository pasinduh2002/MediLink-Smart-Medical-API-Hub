import ballerina/http;
import pasinduw/medilink.database;
import pasinduw/medilink.utils;

service /patients on new http:Listener(9091) {

    # Retrieves all patients in FHIR format.
    # + return - Array of FHIRPatient records
    resource function get .() returns database:FHIRPatient[] {
        utils:logInfo("Microservice [Patient] on port 9091 received request for all patients");
        return database:getPatients();
    }

    # Retrieves a specific patient by ID in FHIR format.
    # + id - Patient ID
    # + return - FHIRPatient record or 404 Not Found error
    resource function get [string id]() returns database:FHIRPatient|http:NotFound {
        utils:logInfo("Microservice [Patient] on port 9091 received request for patient ID: " + id);
        database:FHIRPatient? patient = database:getPatientById(id);
        if patient is database:FHIRPatient {
            return patient;
        }
        utils:logError("Patient ID " + id + " not found");
        return <http:NotFound>{};
    }
}

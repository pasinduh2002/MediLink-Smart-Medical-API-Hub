import ballerina/sql;
import ballerinax/sqlite;
import ballerina/io;
import ballerina/log;
import ballerina/lang.value;

// Define public FHIR types (retaining the same interface so services don't break!)
public type FHIRPatient record {|
    string resourceType = "Patient";
    string id;
    boolean active;
    json name;
    string gender;
    string birthDate;
    json managingOrganization;
    string conditionSummary;
|};

public type FHIRDiagnosticReport record {|
    string resourceType = "DiagnosticReport";
    string id;
    string status;
    json code;
    json subject;
    string effectiveDateTime;
    string issued;
    string conclusion;
|};

public type FHIRMedicationRequest record {|
    string resourceType = "MedicationRequest";
    string id;
    string status;
    string intent;
    json medicationCodeableConcept;
    json subject;
    string authoredOn;
    json dispenseRequest;
|};

// DB Client initialization
private sqlite:Client|error dbClientResult = new ("medilink.db");

function init() returns error? {
    check initDatabase();
}

# Initializes the SQLite database tables and seeds data if empty.
# + return - error if initialization fails
public function initDatabase() returns error? {
    if dbClientResult is error {
        log:printError("Failed to initialize SQLite client", 'error = dbClientResult);
        return dbClientResult;
    }
    sqlite:Client dbClient = check dbClientResult;

    // Create tables if they do not exist
    _ = check dbClient->execute(`
        CREATE TABLE IF NOT EXISTS patient (
            id TEXT PRIMARY KEY,
            active INTEGER,
            name TEXT,
            gender TEXT,
            birth_date TEXT,
            managing_org TEXT,
            condition_summary TEXT
        )
    `);

    _ = check dbClient->execute(`
        CREATE TABLE IF NOT EXISTS lab (
            id TEXT PRIMARY KEY,
            status TEXT,
            code TEXT,
            subject TEXT,
            effective_date_time TEXT,
            issued TEXT,
            conclusion TEXT
        )
    `);

    _ = check dbClient->execute(`
        CREATE TABLE IF NOT EXISTS pharmacy (
            id TEXT PRIMARY KEY,
            status TEXT,
            intent TEXT,
            medication TEXT,
            subject TEXT,
            authored_on TEXT,
            dispense_request TEXT
        )
    `);

    // Check if tables are empty, and seed data from data.json if they are
    int patientCount = check getTableCount(dbClient, "patient");
    if patientCount == 0 {
        log:printInfo("SQLite database empty. Seeding data from data.json...");
        check seedDatabase(dbClient);
    } else {
        log:printInfo("SQLite database contains existing records. Skipping seed.");
    }
    return;
}

// Helper to query row count
function getTableCount(sqlite:Client dbClient, string tableName) returns int|error {
    stream<record {| int cnt; |}, sql:Error?> resultStream = ();
    if tableName == "patient" {
        resultStream = dbClient->query(`SELECT COUNT(*) as cnt FROM patient`);
    } else if tableName == "lab" {
        resultStream = dbClient->query(`SELECT COUNT(*) as cnt FROM lab`);
    } else {
        resultStream = dbClient->query(`SELECT COUNT(*) as cnt FROM pharmacy`);
    }
    var row = resultStream.next();
    check resultStream.close();
    if row is record {| record {} value; |} {
        record {| int cnt; |} c = check row.value.cloneWithType();
        return c.cnt;
    }
    return 0;
}

// Seed helper
function seedDatabase(sqlite:Client dbClient) returns error? {
    json content = check io:fileReadJson("data.json");

    // Patients
    json[] patientsJson = check content.patients.ensureType();
    foreach json p in patientsJson {
        FHIRPatient patient = check p.cloneWithType(FHIRPatient);
        _ = check dbClient->execute(`
            INSERT INTO patient (id, active, name, gender, birth_date, managing_org, condition_summary)
            VALUES (${patient.id}, ${patient.active ? 1 : 0}, ${patient.name.toJsonString()}, 
                    ${patient.gender}, ${patient.birthDate}, ${patient.managingOrganization.toJsonString()}, 
                    ${patient.conditionSummary})
        `);
    }

    // Labs
    json[] labsJson = check content.labs.ensureType();
    foreach json l in labsJson {
        FHIRDiagnosticReport report = check l.cloneWithType(FHIRDiagnosticReport);
        _ = check dbClient->execute(`
            INSERT INTO lab (id, status, code, subject, effective_date_time, issued, conclusion)
            VALUES (${report.id}, ${report.status}, ${report.code.toJsonString()}, 
                    ${report.subject.toJsonString()}, ${report.effectiveDateTime}, 
                    ${report.issued}, ${report.conclusion})
        `);
    }

    // Pharmacy
    json[] pharmacyJson = check content.pharmacy.ensureType();
    foreach json m in pharmacyJson {
        FHIRMedicationRequest req = check m.cloneWithType(FHIRMedicationRequest);
        _ = check dbClient->execute(`
            INSERT INTO pharmacy (id, status, intent, medication, subject, authored_on, dispense_request)
            VALUES (${req.id}, ${req.status}, ${req.intent}, ${req.medicationCodeableConcept.toJsonString()}, 
                    ${req.subject.toJsonString()}, ${req.authoredOn}, ${req.dispenseRequest.toJsonString()})
        `);
    }
    log:printInfo("SQLite seeding completed successfully.");
}

// Database query mapping records
type PatientRow record {|
    string id;
    int active;
    string name;
    string gender;
    string birth_date;
    string managing_org;
    string condition_summary;
|};

type LabRow record {|
    string id;
    string status;
    string code;
    string subject;
    string effective_date_time;
    string issued;
    string conclusion;
|};

type PharmacyRow record {|
    string id;
    string status;
    string intent;
    string medication;
    string subject;
    string authored_on;
    string dispense_request;
|};

public function getPatients() returns FHIRPatient[] {
    if dbClientResult is error { return []; }
    sqlite:Client dbClient = dbClientResult;
    
    stream<PatientRow, sql:Error?> resultStream = dbClient->query(`SELECT * FROM patient`);
    FHIRPatient[] patients = [];
    
    error? e = from PatientRow r in resultStream
        do {
            json|error nameJson = value:fromJsonString(r.name);
            json|error orgJson = value:fromJsonString(r.managing_org);
            if nameJson is json && orgJson is json {
                patients.push({
                    id: r.id,
                    active: r.active == 1,
                    name: nameJson,
                    gender: r.gender,
                    birthDate: r.birth_date,
                    managingOrganization: orgJson,
                    conditionSummary: r.condition_summary
                });
            }
        };
    
    if e is error {
        log:printError("Error scanning patients stream", 'error = e);
    }
    return patients;
}

public function getPatientById(string id) returns FHIRPatient? {
    if dbClientResult is error { return (); }
    sqlite:Client dbClient = dbClientResult;

    stream<PatientRow, sql:Error?> resultStream = dbClient->query(`SELECT * FROM patient WHERE id = ${id}`);
    var row = resultStream.next();
    error? closeErr = resultStream.close();
    if closeErr is error {
        log:printError("Error closing database stream", 'error = closeErr);
    }
    
    if row is record {| record {} value; |} {
        PatientRow|error r = row.value.cloneWithType(PatientRow);
        if r is PatientRow {
            json|error nameJson = value:fromJsonString(r.name);
            json|error orgJson = value:fromJsonString(r.managing_org);
            if nameJson is json && orgJson is json {
                return {
                    id: r.id,
                    active: r.active == 1,
                    name: nameJson,
                    gender: r.gender,
                    birthDate: r.birth_date,
                    managingOrganization: orgJson,
                    conditionSummary: r.condition_summary
                };
            }
        }
    }
    return ();
}

public function getLabReports() returns FHIRDiagnosticReport[] {
    if dbClientResult is error { return []; }
    sqlite:Client dbClient = dbClientResult;
    
    stream<LabRow, sql:Error?> resultStream = dbClient->query(`SELECT * FROM lab`);
    FHIRDiagnosticReport[] reports = [];
    
    error? e = from LabRow r in resultStream
        do {
            json|error codeJson = value:fromJsonString(r.code);
            json|error subjectJson = value:fromJsonString(r.subject);
            if codeJson is json && subjectJson is json {
                reports.push({
                    id: r.id,
                    status: r.status,
                    code: codeJson,
                    subject: subjectJson,
                    effectiveDateTime: r.effective_date_time,
                    issued: r.issued,
                    conclusion: r.conclusion
                });
            }
        };
        
    if e is error {
        log:printError("Error scanning lab reports stream", 'error = e);
    }
    return reports;
}

public function getLabReportById(string id) returns FHIRDiagnosticReport? {
    if dbClientResult is error { return (); }
    sqlite:Client dbClient = dbClientResult;

    stream<LabRow, sql:Error?> resultStream = dbClient->query(`SELECT * FROM lab WHERE id = ${id}`);
    var row = resultStream.next();
    error? closeErr = resultStream.close();
    if closeErr is error {
        log:printError("Error closing database stream", 'error = closeErr);
    }

    if row is record {| record {} value; |} {
        LabRow|error r = row.value.cloneWithType(LabRow);
        if r is LabRow {
            json|error codeJson = value:fromJsonString(r.code);
            json|error subjectJson = value:fromJsonString(r.subject);
            if codeJson is json && subjectJson is json {
                return {
                    id: r.id,
                    status: r.status,
                    code: codeJson,
                    subject: subjectJson,
                    effectiveDateTime: r.effective_date_time,
                    issued: r.issued,
                    conclusion: r.conclusion
                };
            }
        }
    }
    return ();
}

public function getMedicines() returns FHIRMedicationRequest[] {
    if dbClientResult is error { return []; }
    sqlite:Client dbClient = dbClientResult;
    
    stream<PharmacyRow, sql:Error?> resultStream = dbClient->query(`SELECT * FROM pharmacy`);
    FHIRMedicationRequest[] requests = [];
    
    error? e = from PharmacyRow r in resultStream
        do {
            json|error medJson = value:fromJsonString(r.medication);
            json|error subjectJson = value:fromJsonString(r.subject);
            json|error dispenseJson = value:fromJsonString(r.dispense_request);
            if medJson is json && subjectJson is json && dispenseJson is json {
                requests.push({
                    id: r.id,
                    status: r.status,
                    intent: r.intent,
                    medicationCodeableConcept: medJson,
                    subject: subjectJson,
                    authoredOn: r.authored_on,
                    dispenseRequest: dispenseJson
                });
            }
        };
        
    if e is error {
        log:printError("Error scanning pharmacy stream", 'error = e);
    }
    return requests;
}

public function getMedicineById(string id) returns FHIRMedicationRequest? {
    if dbClientResult is error { return (); }
    sqlite:Client dbClient = dbClientResult;

    stream<PharmacyRow, sql:Error?> resultStream = dbClient->query(`SELECT * FROM pharmacy WHERE id = ${id}`);
    var row = resultStream.next();
    error? closeErr = resultStream.close();
    if closeErr is error {
        log:printError("Error closing database stream", 'error = closeErr);
    }

    if row is record {| record {} value; |} {
        PharmacyRow|error r = row.value.cloneWithType(PharmacyRow);
        if r is PharmacyRow {
            json|error medJson = value:fromJsonString(r.medication);
            json|error subjectJson = value:fromJsonString(r.subject);
            json|error dispenseJson = value:fromJsonString(r.dispense_request);
            if medJson is json && subjectJson is json && dispenseJson is json {
                return {
                    id: r.id,
                    status: r.status,
                    intent: r.intent,
                    medicationCodeableConcept: medJson,
                    subject: subjectJson,
                    authoredOn: r.authored_on,
                    dispenseRequest: dispenseJson
                };
            }
        }
    }
    return ();
}

public function getSystemSnapshot() returns json {
    return {
        patients: getPatients(),
        labs: getLabReports(),
        pharmacy: getMedicines()
    };
}

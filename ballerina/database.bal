type Patient record {|
    int id;
    string name;
    string condition;
|};

type LabReport record {|
    int patientId;
    string report;
    string status;
|};

type Medicine record {|
    string medicine;
    int stock;
|};

final Patient[] patientDatabase = [
    {id: 1, name: "John Doe", condition: "Diabetes"},
    {id: 2, name: "Jane Smith", condition: "Hypertension"},
    {id: 3, name: "Amaya Perera", condition: "Asthma"},
    {id: 4, name: "Nimal Fernando", condition: "Routine Checkup"}
];

final LabReport[] labDatabase = [
    {patientId: 1, report: "Blood Test", status: "Completed"},
    {patientId: 2, report: "X-Ray", status: "Pending"},
    {patientId: 3, report: "Spirometry", status: "Completed"},
    {patientId: 4, report: "Urine Analysis", status: "In Progress"}
];

final Medicine[] pharmacyDatabase = [
    {medicine: "Metformin", stock: 20},
    {medicine: "Amlodipine", stock: 5},
    {medicine: "Salbutamol", stock: 13},
    {medicine: "Paracetamol", stock: 42}
];

public function getPatients() returns json {
    return patientDatabase;
}

public function getLabReports() returns json {
    return labDatabase;
}

public function getMedicines() returns json {
    return pharmacyDatabase;
}

public function getSystemSnapshot() returns json {
    return {
        patients: patientDatabase,
        labs: labDatabase,
        pharmacy: pharmacyDatabase
    };
}

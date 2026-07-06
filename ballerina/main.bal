import ballerina/http;
import ballerina/time;
import pasinduw/medilink.database;
import pasinduw/medilink.utils;

// Port 9090 = Centralized API Gateway Hub
listener http:Listener ep = new (9090);

// HTTP clients to invoke underlying microservices
final http:Client patientClient = check new ("http://localhost:9091/patients");
final http:Client labClient = check new ("http://localhost:9092/labs");
final http:Client pharmacyClient = check new ("http://localhost:9093/pharmacy");

// Shared interceptor instances
final RateLimiter rateLimiter = new;
final JWTAuthInterceptor authInterceptor = new;

# Rate Limiter Interceptor class
# Resets request counts every 60 seconds
public service class RateLimiter {
    *http:RequestInterceptor;

    private map<int> requestCounts = {};
    private time:Utc lastReset = time:utcNow();
    private decimal limitInterval = 60.0;
    private int maxRequests = 15; // 15 requests per minute limit for testing

    resource function intercept(http:RequestContext ctx, http:Request req) returns http:Response|http:NextService|error? {
        time:Utc now = time:utcNow();
        decimal diff = time:utcDiffSeconds(now, self.lastReset);
        if diff >= self.limitInterval {
            self.requestCounts.clear();
            self.lastReset = now;
        }

        string ip = req.getRemoteAddress().host;
        int count = self.requestCounts.hasKey(ip) ? self.requestCounts.get(ip) : 0;
        if count >= self.maxRequests {
            http:Response res = new;
            res.statusCode = 429;
            res.setTextPayload("Too Many Requests: Rate limit of " + self.maxRequests.toString() + " requests/minute exceeded.");
            return res;
        }
        self.requestCounts[ip] = count + 1;
        return ctx.next();
    }
}

# JWT Authentication Simulator Interceptor class
# Inspects Authorization header for valid mock JWT
public service class JWTAuthInterceptor {
    *http:RequestInterceptor;

    resource function intercept(http:RequestContext ctx, http:Request req) returns http:Response|http:NextService|error? {
        string|http:HeaderNotFoundError authHeader = req.getHeader("Authorization");
        if authHeader is http:HeaderNotFoundError || !authHeader.startsWith("Bearer ") {
            http:Response res = new;
            res.statusCode = 401;
            res.setTextPayload("Unauthorized: Missing or invalid Authorization header. Expected 'Bearer medilink-jwt-token-example-12345'");
            return res;
        }

        string token = authHeader.substring(7).trim();
        // Validate mock token
        if token != "medilink-jwt-token-example-12345" {
            http:Response res = new;
            res.statusCode = 403;
            res.setTextPayload("Forbidden: Invalid JWT token");
            return res;
        }

        return ctx.next();
    }
}

// Public API Endpoints (Health Check and Local Cache Snapshot)
@http:ServiceConfig {
    interceptors: [rateLimiter]
}
service /api/v1 on ep {

    # Gateway Health Check
    # + return - Status string
    resource function get health() returns string {
        return "MediLink API Hub is up and running with local database support!";
    }

    # Retrieve local DB snapshot directly (for debug/demo)
    # + return - Full snapshot JSON
    resource function get snapshot() returns json {
        utils:logInfo("Gateway received request for database snapshot");
        return database:getSystemSnapshot();
    }
}

// Secured Orchestrated API Endpoints (Aggregates microservice requests)
@http:ServiceConfig {
    interceptors: [rateLimiter, authInterceptor]
}
service /api/v1/hub on ep {

    # Retrieve patient records aggregated from the Patient Microservice
    # + return - JSON payload or internal error
    resource function get patients() returns json|http:InternalServerError {
        utils:logInfo("Gateway orchestrator routing request to Patient Microservice (port 9091)...");
        json|error res = patientClient->/;
        if res is error {
            utils:logError("Failed to fetch patients from microservice", res);
            return <http:InternalServerError>{body: "Internal error: Failed to connect to Patient Microservice on port 9091"};
        }
        return res;
    }

    # Retrieve patient by ID
    # + id - Patient ID
    # + return - JSON payload or error status
    resource function get patients/[string id]() returns json|http:InternalServerError|http:NotFound {
        utils:logInfo("Gateway orchestrator routing request to Patient Microservice for patient ID: " + id);
        json|error res = patientClient->/[id];
        if res is error {
            if res is http:ClientRequestError && res.detail().statusCode == 404 {
                return <http:NotFound>{body: "Patient ID " + id + " not found"};
            }
            utils:logError("Failed to fetch patient ID " + id + " from microservice", res);
            return <http:InternalServerError>{body: "Internal error: Failed to connect to Patient Microservice"};
        }
        return res;
    }

    # Retrieve lab reports aggregated from the Lab Microservice
    # + return - JSON payload or internal error
    resource function get labs() returns json|http:InternalServerError {
        utils:logInfo("Gateway orchestrator routing request to Lab Microservice (port 9092)...");
        json|error res = labClient->/;
        if res is error {
            utils:logError("Failed to fetch lab reports from microservice", res);
            return <http:InternalServerError>{body: "Internal error: Failed to connect to Lab Microservice on port 9092"};
        }
        return res;
    }

    # Retrieve pharmacy medication requests aggregated from the Pharmacy Microservice
    # + return - JSON payload or internal error
    resource function get pharmacy() returns json|http:InternalServerError {
        utils:logInfo("Gateway orchestrator routing request to Pharmacy Microservice (port 9093)...");
        json|error res = pharmacyClient->/;
        if res is error {
            utils:logError("Failed to fetch medicines from microservice", res);
            return <http:InternalServerError>{body: "Internal error: Failed to connect to Pharmacy Microservice on port 9093"};
        }
        return res;
    }
}

import ballerina/log;

# Logs an information message to the console and logger.
# + msg - The message to be logged
public function logInfo(string msg) {
    log:printInfo(msg);
}

# Logs an error message to the console and logger.
# + msg - The message to be logged
# + err - The optional error associated with the log
public function logError(string msg, error? err = ()) {
    if err is error {
        log:printError(msg, 'error = err);
    } else {
        log:printError(msg);
    }
}

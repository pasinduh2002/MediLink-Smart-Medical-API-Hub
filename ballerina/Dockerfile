# Multi-stage Docker build for high-performance and lightweight execution
FROM ballerina/ballerina:2201.8.0 AS builder

WORKDIR /app
COPY . .
WORKDIR /app/ballerina

# Build the Ballerina package to a fat executable JAR
RUN bal build

# Execution stage using lightweight JRE 17 Alpine image
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app

# Copy the built JAR from builder
COPY --from=builder /app/ballerina/target/bin/medilink.jar .
# Copy data.json since the application reads mock data from it
COPY --from=builder /app/ballerina/data.json .

# Expose gateway port (9090) and microservice ports (9091, 9092, 9093)
EXPOSE 9090
EXPOSE 9091
EXPOSE 9092
EXPOSE 9093

CMD ["java", "-jar", "medilink.jar"]

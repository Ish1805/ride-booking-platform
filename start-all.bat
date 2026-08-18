@echo off
echo Starting H2 TCP Server...
start "H2 Server" cmd /k "java -cp C:\Users\G7\.m2\repository\com\h2database\h2\2.2.224\h2-2.2.224.jar org.h2.tools.Server -tcp -tcpAllowOthers -tcpPort 9093 -ifNotExists -baseDir C:\Project\data"
timeout /t 5

echo Starting Kafka via Docker...
cd /d C:\Project\docker
docker-compose up -d

echo Waiting for Kafka to be ready...
timeout /t 15

echo Starting Ride Service...
start "Ride Service" cmd /k "cd /d C:\Project\ride-booking-service\ride-booking-service && mvnw.cmd spring-boot:run"

timeout /t 10

echo Starting Driver Service...
start "Driver Service" cmd /k "cd /d C:\Project\driver-service && mvnw.cmd spring-boot:run"

timeout /t 5

echo Starting User Service...
start "User Service" cmd /k "cd /d C:\Project\user-service && mvnw.cmd spring-boot:run"

timeout /t 5

echo Starting Payment Service...
start "Payment Service" cmd /k "cd /d C:\Project\payment-service && mvnw.cmd spring-boot:run"

echo All services starting. Check each window for "Started ___Application".
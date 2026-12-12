FROM maven:3.9.9-eclipse-temurin-21-alpine AS build
WORKDIR /app

COPY pom.xml .
RUN mvn -B dependency:go-offline || true

COPY src ./src
RUN mvn -B clean package -DskipTests

FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

RUN addgroup -S velora && adduser -S velora -G velora \
    && mkdir -p /app/uploads/incident-images && chown -R velora:velora /app
COPY --from=build /app/target/*.jar app.jar
RUN chown velora:velora app.jar
USER velora

EXPOSE 8083
ENV JAVA_OPTS="-XX:+UseContainerSupport -Xms96m -Xmx224m"

ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]

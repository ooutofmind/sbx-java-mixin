# Build the kit through java.yaml and publish with the Buildx OCI registry exporter.
ARG JDK_VERSION=25

FROM docker.io/library/eclipse-temurin:${JDK_VERSION} AS jdk

FROM scratch
COPY --from=jdk /opt/java/openjdk/ /opt/java/openjdk/

# Sandbox kit composition appends this directory to the workload's PATH.
ENV PATH=/opt/java/openjdk/bin

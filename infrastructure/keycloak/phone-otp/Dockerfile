# Keycloak with the Afya Hub phone sign-in step (docs/security/OTP_LOGIN_THREAT_MODEL.md). The step is compiled against the
# jars of the same Keycloak version it runs in, so a version change is a rebuild, never a mismatch.
ARG KEYCLOAK_VERSION=26.8.2

FROM quay.io/keycloak/keycloak:${KEYCLOAK_VERSION} AS keycloak-libs

# Pinned by digest: the compiler image must not change underneath a build.
FROM maven:3.9-eclipse-temurin-21-alpine@sha256:308cba8b638ed7e4658cea3f8399066219466211c805f6d5728c3c9c7614661b AS build
COPY --from=keycloak-libs /opt/keycloak/lib/lib /keycloak-libs
COPY src /src
RUN mkdir /out /classes \
 && javac --release 21 -Xlint:all -cp "/keycloak-libs/main/*:/keycloak-libs/boot/*" -d /classes $(find /src -name '*.java') \
 && cp -r /src/META-INF /classes/ \
 && jar cf /out/afya-phone-otp.jar -C /classes .

FROM quay.io/keycloak/keycloak:${KEYCLOAK_VERSION}
COPY --from=build /out/afya-phone-otp.jar /opt/keycloak/providers/afya-phone-otp.jar

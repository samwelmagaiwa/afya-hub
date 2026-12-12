# afya-hub

Tanzania-wide integrated healthcare platform (marketplace and care-coordination layer). Insurance and rebuilding PACS are out of scope.

| Directory | Contents |
|---|---|
| `mobile/` | One modular Flutter app (patient and provider areas) |
| `web/` | One Angular workspace, five portals |
| `backend-api/` | Java Spring Boot modular monolith |
| `infrastructure/` | Docker, gateway, Keycloak, PostgreSQL/PostGIS, Redis, RabbitMQ, MinIO, monitoring, Kubernetes (later) |
| `integrations/` | Partner-facing artefacts: regulators, payments, SMS, email, hospital systems, PACS |
| `docs/` | The v1.1 specification as Markdown (start with `00_ALL_DOCUMENTS_v1.1.md`) |
| `scripts/` | Development, deployment, backup and maintenance scripts |
| `.github/workflows/` | CI pipelines (path-based triggers) |

## Layout (HCP-ARCH-003 section 21)

Every folder below is already in place; feature code is added module by module. Empty folders hold a `.gitkeep` so Git keeps them.

```
backend-api/src/main/java/tz/healthcare/
  shared/        config  security  error  api  audit  events  util
  modules/<m>/   domain/{model,enums,events,exceptions,repository}
                 application/{command,query,service,dto,mapper,port}
                 infrastructure/{persistence/{entity,repository,adapter},messaging,integration}
                 presentation/rest
  (19 modules: identity patient professional facility discovery appointment encounter clinical nursing
   laboratory radiology pharmacy telehealth emergency payment followup notification integration compliance)
backend-api/src/test/java/tz/healthcare/   modules/<m>/{domain,application,infrastructure,presentation}  architecture  security  shared

mobile/lib/    app  core/{config,constants,network,security,routing,storage,errors}  shared/{design_system,widgets,models,services}
               features/{common,patient,provider}/<feature>  l10n
web/projects/  <portal>/src/app/{core/{authentication,authorization,interceptors,guards,services},shared/{components,directives,pipes},layouts,features/<feature>}
               shared/src/lib/{auth,api-client,ui,design-tokens,i18n}
integrations/  <system>/{specs,sandbox,contract-tests,onboarding-notes}
docs/          architecture api database security deployment user-guides requirements (plus the Markdown specification)
```

The feature lists of the facility, provider, support and compliance portals are proposed from each portal's purpose; the documents do not list them yet. The admin portal's list comes from HCP-UX-004 section 23.

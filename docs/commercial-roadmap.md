# Commercial version — security backlog

Deferred for the current single-user prototype:

- restrict CORS to the published mobile/web origins;
- rate-limit the AI endpoints (`/api/chat`, `/api/quiz`, `/api/concept`);
- disable or authenticate `/api/log` in production;
- add authentication and replace FCM-token identity with an authenticated user id;
- add request validation, monitoring, and abuse/cost alerts.

These controls must be completed before public or commercial release.

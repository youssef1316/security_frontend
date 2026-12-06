# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users
SecureLearn is university coursework for a security module. The main audience is the markers and lecturers who grade it, plus demo users who sign in with seeded accounts. Inside the app there are six roles: Student, TA, Lecturer, Course Director, Students Admin and System Admin. Each role does its own daily LMS work: courses, assignments, submissions, grades, announcements, guidance, user and student administration, and security settings.

## Product Purpose
A role-based learning management system whose main point is secure design: cookie sessions with CSRF protection, strict CSP, no secrets on the client, input validation and role guards. Success means a marker can see that it is both secure and a polished, usable product.

## Positioning
Security is visible in how the product works, not added on top: a same-origin build with no CDN, server-owned authorization, and clear error and session handling.

## Operating Context
Flutter Web client (`lib/`) talking to an ASP.NET Core backend (`../backend`). Desktop browsers come first (Chrome, Edge, Firefox, Safari). Layout is responsive through one `AppScaffold`: NavigationRail at width >= 840, Drawer below that, content capped at 1200.

## Capabilities and Constraints
- Release build: `flutter build web --release --csp --no-web-resources-cdn`. Every asset, including fonts, must be bundled. No third-party hosts.
- Fonts: any font must be bundled in `assets/fonts/` with its licence. The CanvasKit fallback rule from FD9 still applies (`fontFallbackBaseUrl` set to same origin).
- Light mode only (FD14 stays).
- Styling goes through the theme and shared widgets in `lib/core/ui`, not per-widget styling.
- 1004 tests, `flutter analyze` and `test/security_sweep_test.dart` must stay green.
- Latin-only content.
- Redesign allowances (user decision, 2026-11-27): a custom palette may replace the single Material seed; a new bundled font may replace Roboto; subtle purposeful motion is allowed. Dark mode stays out. Illustrations and decorative images stay out.

## Brand Commitments
Name: SecureLearn. No logo or other brand assets are committed.

## Evidence on Hand
Seeded demo data from the backend only. No real users, testimonials or metrics. Do not invent any.

## Product Principles
1. Trust comes first: every screen should feel safe and clear about what it does.
2. Role clarity: users always know who they are signed in as and what they may do.
3. Errors and session states are explicit and never hidden.
4. Consistency through shared widgets beats one-off styling.

## Accessibility & Inclusion
WCAG AA contrast. Never use colour alone for status. Minimum tap target 48x48, visible focus rings, keyboard access, semantic labels, and reduced-motion support for any motion.

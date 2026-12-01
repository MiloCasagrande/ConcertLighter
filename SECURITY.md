# Security Policy

## Supported Versions

Only the latest release on `main` receives security fixes.

## Reporting a Vulnerability

Please do not open a public issue for security problems.

Report vulnerabilities privately through GitHub: open the repository's **Security** tab and choose **Report a vulnerability**. Include:

- the affected area (for example microphone, camera, or stored preferences),
- the version or commit, and the platform and device,
- steps that reproduce the problem,
- the impact you expect.

You should receive an acknowledgement within 7 days. Once the issue is confirmed, a fix and an advisory will be published, and you will be credited unless you prefer otherwise.

## Scope

Of particular interest are issues that break the app's privacy guarantees: microphone audio being written to disk or sent over the network, the microphone or camera staying active when the user has not enabled them or the app is in the background, or permissions being requested without user action.

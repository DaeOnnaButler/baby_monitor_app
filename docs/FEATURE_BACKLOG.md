# SoundScope — Feature Backlog

This document tracks proposed features, future enhancements, technical dependencies, and development considerations for SoundScope.

## Priority Definitions

- **P0 — Critical:** Security, privacy, safety, or essential application infrastructure.
- **P1 — High:** Core application or research functionality.
- **P2 — Medium:** Healthcare accessibility and major user experience enhancements.
- **P3 — Enhancement:** Personalization and additional visual features.

---

## SS-001 — Shared Patient Profile

**Priority:** P1  
**Status:** In development

Allow users to create and manage personal and pregnancy information that can be accessed across the application.

**Requirements**

- Editable personal information.
- Optional preferred name.
- Optional baby nickname.
- Estimated due date.
- Persistent storage.
- Shared profile updates.
- Ability to remove saved information.

**Dependencies:** Profile model, storage service, pregnancy calculator.

## SS-002 — Pregnancy Growth Tracker

**Priority:** P1  
**Status:** Planned

Provide estimated pregnancy progress and educational information based on the user's entered due date.

**Requirements**

- Estimated gestational age.
- Trimester and countdown.
- Weekly educational information.
- Fruit and vegetable size comparisons.
- Pregnancy milestones.
- Support for missing due dates and changes in pregnancy status.

**Considerations:** Educational information must be reviewed for accuracy. Size comparisons are illustrative and do not represent individual fetal measurements.

## SS-003 — My Memories

**Priority:** P1  
**Status:** Core functionality implemented

Allow users to capture and revisit meaningful audio recordings.

**Implemented**

- Audio recording and playback.
- Custom recording names.
- Automatic date and time naming.
- Personal notes.
- Favorites.
- Persistent local storage.
- Search and filtering.
- Editing and deletion.

**Future enhancements**

- Pregnancy week associated with recordings.
- Actual waveform visualization.
- Chronological pregnancy timeline.
- Optional audio sharing.
- Secure cloud backup.
- Account-specific storage.

Personal recordings must not automatically become research data.

## SS-004 — Daily Wellness Log

**Priority:** P1  
**Status:** Planned

Allow users to document their daily wellness and pregnancy experiences.

**Potential features**

- Mood.
- Energy.
- Sleep.
- Symptoms.
- Personal journal.
- Appointment notes.
- Historical wellness trends.

The log should support optional entries without making diagnostic claims.

## SS-005 — Authentication and Secure Storage

**Priority:** P0  
**Status:** Planned

Establish secure accounts and appropriate data protection before collecting real patient or participant information.

**Requirements**

- Secure authentication.
- Account-specific data isolation.
- Encryption.
- Consent management.
- Secure data deletion.
- Researcher access controls.
- Data retention policies.
- Secure backend infrastructure.

## SS-006 — GPS and Location Services

**Priority:** P1  
**Status:** Planned

Establish a reusable location service for research and healthcare accessibility.

**Requirements**

- Foreground location access.
- Optional consented background collection.
- Permission handling.
- Location accuracy controls.
- Manual location entry.
- Battery optimization.
- Offline handling.

Care Finder location access must be independent of research-related location tracking consent.

## SS-007 — Accelerometer Monitoring

**Priority:** P1  
**Status:** Planned

Collect consented movement information to support activity and digital phenotyping research.

**Dependencies:** Research protocol, permissions, secure storage, background services.

## SS-008 — Ellona Environmental Monitoring

**Priority:** P1  
**Status:** Feasibility assessment required

Investigate integration with Ellona environmental monitoring systems.

**Potential functionality**

- Environmental data retrieval.
- Exposure assessment.
- Geographic and temporal synchronization.
- Environmental trend analysis.

Available measurements, API access, licensing, and data quality must be confirmed.

## SS-009 — Beiwe Digital Phenotyping

**Priority:** P1  
**Status:** Feasibility assessment required

Investigate integration with Beiwe for consented digital phenotyping research.

**Potential functionality**

- Passive sensor collection.
- Behavioral and activity patterns.
- Longitudinal research data.
- Secure synchronization.
- Participant-controlled research permissions.

Integration architecture and platform compatibility must be evaluated before implementation.

## SS-010 — My Insurance

**Priority:** P2  
**Status:** Proposed

Allow users to optionally manage their health insurance information.

**Potential functionality**

- Insurance provider.
- Specific plan and network.
- Plan type.
- Primary and secondary insurance.
- Member ID and group number.
- Digital insurance card.
- Insurance customer service contact.
- Official provider directory links.

**Dependencies**

- Secure authentication.
- Encrypted sensitive data storage.
- Account isolation.
- Privacy and security assessment.

Only information necessary for the feature should be collected. Insurance card images and identifiers should remain optional.

## SS-011 — Care Finder

**Priority:** P2  
**Status:** Proposed

Help users locate appropriate healthcare resources based on their current or selected location.

**Potential functionality**

- Nearby healthcare facilities.
- Insurance network filtering.
- OB-GYN and prenatal care.
- Maternal-fetal medicine specialists.
- Hospitals and emergency departments.
- Labor and delivery departments.
- Urgent care.
- Pharmacies.
- Community health centers.
- Facility contact information.
- Directions and saved facilities.

**Potential integrations**

- Flutter Geolocator.
- Google Maps or Mapbox.
- Healthcare facility directories.
- NPPES/NPI Registry.
- Insurance provider directories and APIs.

**Dependencies:** Location services, insurance profile, secure storage, reliable provider directory access.

**Safety requirements**

- Never guarantee insurance coverage without appropriate confirmation.
- Display the source and freshness of network information.
- Distinguish reported, unconfirmed, and out-of-network status.
- Never prioritize insurance coverage over emergency medical care.
- Support manual searches without requiring GPS permission.

## SS-012 — Travel Mode

**Priority:** P2  
**Status:** Proposed

Support users who are traveling away from their usual healthcare providers.

**Potential functionality**

- Destination search.
- Travel dates.
- Nearby maternity care at the destination.
- Out-of-state insurance resources.
- Saved hospitals and healthcare facilities.
- Offline emergency contact information.
- Contact information for regular healthcare providers.
- International travel support.

**Dependencies:** Care Finder, insurance profile, location services, reliable destination-specific healthcare information.

## SS-013 — Emergency Assistance

**Priority:** P0 safety requirements / P2 feature implementation  
**Status:** Proposed

Provide rapid access to appropriate emergency resources.

**Potential functionality**

- Emergency services shortcut.
- Nearby emergency departments.
- Maternity care resources.
- Emergency contacts.
- Location-appropriate emergency numbers.
- Offline emergency information.

**Safety requirements**

- Emergency access must not depend on insurance verification.
- Emergency resources should remain accessible without completing a profile.
- Do not delay emergency treatment.
- Do not present unvalidated medical triage or diagnostic recommendations.
- Verify emergency contact information by region.

## SS-014 — Personalized Appearance

**Priority:** P3  
**Status:** Planned

Allow users to customize the appearance of SoundScope without gender-based restrictions.

**Proposed palettes**

- Lavender.
- Blush Pink.
- Baby Blue.
- Sage Green.
- Honey & Cream.
- Peach Blossom.
- Ocean.
- Earth Tones.

**Additional features**

- Theme preview.
- Persistent preferences.
- Light and dark modes.
- System appearance.
- Custom accent colors.
- Text size.
- High contrast.
- Reset to default.

## SS-015 — Animated Opening and Loading Experience

**Priority:** P3  
**Status:** Planned

Create a welcoming, pregnancy-themed application experience.

**Potential functionality**

- Animated SoundScope logo.
- Gentle waveform animation.
- Fruit and vegetable pregnancy illustrations.
- Pregnancy growth transitions.
- Theme-adaptive animations.
- Reduced-motion settings.

Animations must not unnecessarily delay application access.

## SS-016 — Researcher Dashboard

**Priority:** P1  
**Status:** Planned

Provide authorized researchers with a separate interface for approved research data.

**Potential functionality**

- Participant management.
- Research data visualization.
- Data quality monitoring.
- Longitudinal analysis.
- Environmental exposure summaries.
- Activity and location summaries.
- Audio research data.
- Standardized data export.

**Dependencies:** Secure backend, authorization, research protocol, consent management, data governance.

## SS-017 — Secure Messaging

**Priority:** P1  
**Status:** Planned

Provide secure communication between users and appropriately authorized recipients.

**Requirements**

- Authenticated messaging.
- Recipient authorization.
- Conversation history.
- Notification preferences.
- Secure transmission and storage.
- Clear communication availability expectations.

Messaging must not imply continuous clinical monitoring or emergency response.

---

## Technical Debt and Known Limitations

- Existing informational Flutter analyzer issues.
- Debug print statements in legacy application pages.
- Simulated login and registration.
- Hardcoded developer access in legacy authentication code.
- Duplicate legacy page implementations.
- Simulated audio waveform.
- Local prototype storage without app-level encryption.
- No account-specific data isolation.
- Swift Package Manager compatibility warning.
- Android build and device testing pending.
- Automated test coverage pending.
- Clinical validation pending.

## Future Ideas

New feature proposals should include:

- Feature name.
- Description and intended benefit.
- Priority.
- Technical dependencies.
- Privacy and safety considerations.
- Acceptance criteria.
- Implementation status.

New ideas can be documented here without changing the current development milestone.
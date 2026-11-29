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

### Patient Comfort and Pregnancy Preferences

- [ ] Include reassuring developmental variability statements.
- [ ] Clearly distinguish illustrations from fetal measurements.
- [ ] Allow users to disable weekly size comparisons.
- [ ] Allow users to hide developmental information.
- [ ] Allow users to hide pregnancy progress and countdowns.
- [ ] Allow users to disable weekly collectible illustrations.
- [ ] Persist individual pregnancy preferences.
- [ ] Synchronize preferences across application pages.
- [ ] Support pausing or discontinuing pregnancy updates.
- [ ] Provide sensitive pregnancy completion and loss controls.
- [ ] Review educational language for medical accuracy
      and emotional sensitivity.

### Future Enhancements — My Growing Collection

- Unique weekly illustrations from weeks 0–42.
- Approximate length-based size comparisons.
- Weekly collectible pregnancy milestone cards.
- Optional weekly illustration reveals.
- Personalized pregnancy milestone sharing.
- Integration with My Memories and personal journal entries.
- Digital pregnancy scrapbook.
- Optional illustration collections.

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

## SS-019 — Multiple Pregnancy Support and Multi-Fetal Audio Processing

**Priority:** P1 — Core application and research functionality  
**Status:** Planned

### Purpose

Ensure SoundScope supports singleton pregnancies, twins, triplets, and higher-order multiple pregnancies through an extensible patient, pregnancy, and fetal data architecture.

Investigate the feasibility of distinguishing potential fetal-origin acoustic signals from multiple babies within the same pregnancy.

### Patient Experience

- [ ] Optional number of expected babies.
- [ ] Support for unknown or unconfirmed pregnancy plurality.
- [ ] Individual baby profiles.
- [ ] Optional individual baby nicknames.
- [ ] Shared pregnancy timeline.
- [ ] Individual baby observations.
- [ ] Pregnancy-level and baby-specific audio memories.
- [ ] Multiple pregnancy support within My Growing Collection.
- [ ] Previous pregnancy history.
- [ ] Sensitive management of changes in pregnancy status, including the loss of one baby in a multiple pregnancy.

### Data Architecture

- [ ] Separate maternal and pregnancy profiles.
- [ ] Support multiple baby profiles per pregnancy.
- [ ] Persistent unique identifiers for each baby.
- [ ] Associate recordings with one, multiple, or unidentified fetal sources.
- [ ] Distinguish personal recording labels from validated source attribution.
- [ ] Preserve pregnancy history and associated memories.
- [ ] Migrate existing singleton profile information without data loss.

### Audio Acquisition and Signal Processing

- [ ] Assess single-sensor recording limitations.
- [ ] Investigate synchronized multichannel audio acquisition.
- [ ] Investigate multiple abdominal sensor configurations.
- [ ] Investigate environmental reference microphones.
- [ ] Investigate maternal physiological reference signals.
- [ ] Experimental multi-fetal acoustic source separation.
- [ ] Investigate overlapping fetal cardiac and movement-related signals.
- [ ] Evaluate sensor placement and fetal position effects.
- [ ] Identify ambiguous and unidentified acoustic signals.
- [ ] Assess source attribution uncertainty.
- [ ] Validate signal separation against appropriate independent reference measurements.

### Research Considerations

- Differences between singleton and multiple pregnancies.
- Chorionicity and amnionicity, when relevant and clinically documented.
- Fetal positioning and movement.
- Maternal physiological interference.
- Sensor placement and recording quality.
- Appropriate reference measurements and validation datasets.
- Separate evaluation of algorithm performance in singleton and multiple pregnancies.

### Safety Requirements

SoundScope must not assume that separated acoustic signals originate from different babies without appropriate validation.

The application must not interpret the presence or absence of recorded sounds as evidence of individual fetal well-being. Uncertain or overlapping signals must remain unidentified rather than being assigned to a specific baby without sufficient evidence.

Pregnancy preferences and sensitive pregnancy status controls must accommodate multiple pregnancies without automatically removing information or memories associated with other babies.

**Dependencies:** SS-001, SS-002, SS-003, SS-005, SS-018.
---
## SS-020 — Pregnancy History and Longitudinal Pregnancy Support

**Priority:** P1 — Foundational data architecture / P2 — Full feature implementation  
**Status:** Planned

### Purpose

Allow users to maintain a single SoundScope account across multiple pregnancies while preserving personal memories, wellness information, and pregnancy history.

Users should be able to begin a new pregnancy journey without deleting or overwriting information associated with previous pregnancies.

### Data Architecture

- [ ] Support multiple pregnancy profiles per maternal account.
- [ ] Assign persistent unique pregnancy identifiers.
- [ ] Associate individual baby profiles with their respective pregnancies.
- [ ] Associate audio recordings with pregnancy identifiers.
- [ ] Associate wellness logs and journal entries with pregnancy identifiers where applicable.
- [ ] Maintain pregnancy-specific preferences and status.
- [ ] Preserve historical information during data migrations.
- [ ] Support active and archived pregnancy profiles.

### Patient Experience

- [ ] My Pregnancy History page.
- [ ] Add a new pregnancy.
- [ ] View current pregnancy.
- [ ] View previous pregnancies.
- [ ] Customize pregnancy names.
- [ ] Archive pregnancy information.
- [ ] Preserve previous audio memories.
- [ ] Preserve previous journal entries and wellness logs.
- [ ] Preserve milestone collections.
- [ ] Filter My Memories by pregnancy and baby.
- [ ] Export individual pregnancy memories.
- [ ] Optional digital pregnancy scrapbook.
- [ ] Selectively delete pregnancy information.

### Emotional Well-Being and Accessibility

- [ ] Support sensitive pregnancy completion and loss controls.
- [ ] Allow archiving without requiring a reason.
- [ ] Avoid automatic celebratory messages following pregnancy transitions.
- [ ] Stop pregnancy-related reminders when a pregnancy is archived.
- [ ] Allow users to hide archived pregnancies from their main dashboard.
- [ ] Require confirmation before permanently deleting information.
- [ ] Preserve memories unless the user explicitly chooses to delete them.

### Research Considerations

- Longitudinal maternal health research.
- Within-participant comparisons across pregnancies.
- Pregnancy-specific research consent.
- Separate maternal, pregnancy, and fetal identifiers.
- Historical environmental exposure and wellness analysis.
- Secure historical data retention.
- Participant-controlled research participation.

Personal pregnancy information must remain separate from research data unless appropriate consent and authorization have been obtained.

### Dependencies

SS-001 — Shared Patient Profile  
SS-002 — Pregnancy Growth Tracker  
SS-003 — My Memories  
SS-004 — Daily Wellness Log  
SS-005 — Authentication and Secure Storage  
SS-018 — Advanced Audio Acquisition and Fetal Signal Processing  
SS-019 — Multiple Pregnancy Support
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
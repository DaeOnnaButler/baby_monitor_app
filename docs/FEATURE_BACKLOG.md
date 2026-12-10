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
**Status:** Core prototype implemented and tested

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
**Status:** Core tracker and preferences implemented; content review pending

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

- [x] Include reassuring developmental variability statements.
- [x] Clearly distinguish illustrations from fetal measurements.
- [x] Allow users to disable weekly size comparisons.
- [x] Allow users to hide developmental information.
- [x] Allow users to hide pregnancy progress and countdowns.
- [ ] Allow users to disable weekly collectible illustrations.
- [ ] Persist individual pregnancy preferences.
- [x] Synchronize preferences across application pages.
- [x] Support pausing or discontinuing pregnancy updates.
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
**Status:** Core library and pregnancy-specific collections implemented and tested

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

### Pregnancy-Specific Memory Collections — Implemented

- Pregnancy and baby identifiers.
- Optional pregnancy and baby associations.
- Multiple baby associations per recording.
- Unassigned recording support.
- Backward compatibility with existing recordings.
- Pregnancy and baby-specific filters.
- Combined search and favorite filters.
- Pregnancy and baby nickname search.
- Recording reassignment and unassignment.
- Historical pregnancy audio collections.
- Individual baby audio collections.
- Recording and favorite counts in Pregnancy History.
- Automatic count refresh after returning from My Memories.
- Preservation of recordings during pregnancy lifecycle changes.

### Verification

- 12 audio recording model tests.
- 18 recording storage service tests.
- 22 Audio Monitor manual device checks.
- 33 My Memories manual device checks.
- 24 Pregnancy History audio integration checks.

Personal baby associations do not establish which baby
produced a recorded sound.

## SS-004 — Daily Wellness Log

**Priority:** P1  
**Status:** Next development milestone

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

### Planned Implementation

- [ ] Persistent wellness entry model.
- [ ] Unique wellness entry identifiers.
- [ ] Optional pregnancy associations.
- [ ] Support wellness entries without a current pregnancy.
- [ ] Optional mood and emotional wellness tracking.
- [ ] Optional energy tracking.
- [ ] Optional stress tracking.
- [ ] Optional sleep tracking.
- [ ] Optional physical symptom tracking.
- [ ] Optional hydration and nutrition tracking.
- [ ] Optional activity tracking.
- [ ] Personal journal entries.
- [ ] Appointment notes.
- [ ] Save, edit, and delete entries.
- [ ] Historical entries and calendar navigation.
- [ ] Pregnancy-specific wellness history.
- [ ] Weekly and monthly descriptive summaries.
- [ ] Customizable wellness logging preferences.
- [ ] Historical pregnancy journal integration.
- [ ] Automated model and storage tests.
- [ ] Physical device testing.

### Patient Comfort and Safety

All wellness fields should be optional. Unanswered questions
must remain missing rather than being recorded as zero,
normal, or an automatically selected response.

Users should not be required to log every day.

The wellness log must not diagnose conditions, assess fetal
health, or imply continuous clinical monitoring.

Personal wellness information must remain separate from
research collection unless appropriate consent and
authorization are obtained.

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

## SS-018 — Advanced Audio Acquisition and Fetal Signal Processing

**Priority:** P1 — Core research functionality
**Status:** Planned; basic audio acquisition prototype implemented

### Purpose

Develop and evaluate accessible audio acquisition and
experimental signal processing methods for maternal and
fetal acoustic research.

Investigate whether candidate fetal movement-related sounds
can be distinguished from environmental noise, maternal
physiological sounds, and recording artifacts.

### Audio Acquisition

- [x] Basic in-app microphone recording.
- [x] Basic audio playback.
- [x] Persistent personal audio recordings.
- [x] Basic external audio file selection and playback.
- [ ] Permanent external audio file import.
- [ ] External monitoring device integration.
- [ ] Audio format and metadata preservation.
- [ ] Sensor configuration metadata.
- [ ] Synchronized multichannel audio acquisition.
- [ ] Environmental reference microphone evaluation.
- [ ] Maternal physiological reference signal evaluation.

### Signal Processing

- [ ] Environmental noise reduction.
- [ ] Maternal physiological sound separation.
- [ ] Maternal digestive sound interference reduction.
- [ ] Motion and handling artifact reduction.
- [ ] Candidate fetal movement signal isolation.
- [ ] Fetal cardiac signal feasibility assessment.
- [ ] Bandpass and adaptive filtering.
- [ ] Spectral subtraction.
- [ ] Wavelet-based processing.
- [ ] Time-frequency analysis.
- [ ] Machine learning source separation.
- [ ] Accelerometer-assisted artifact reduction.
- [ ] Multi-fetal source separation feasibility.
- [ ] Recording quality assessment.
- [ ] Signal attribution uncertainty assessment.

### Audio Studio and Visualization

- [ ] Actual waveform visualization.
- [ ] Spectrogram visualization.
- [ ] Original audio playback.
- [ ] Processed audio playback.
- [ ] Residual audio playback.
- [ ] Experimental processing controls.
- [ ] Signal annotation tools.
- [ ] Audio quality indicators.
- [ ] Integration with My Memories.

### Data Integrity

- [ ] Preserve original audio without modification.
- [ ] Store processed audio separately.
- [ ] Preserve recording identifiers.
- [ ] Record processing parameters.
- [ ] Record algorithm versions.
- [ ] Maintain processing provenance.
- [ ] Separate personal audio from research audio.
- [ ] Establish reproducible processing workflows.

### Research and Safety Requirements

- [ ] Evaluate phone microphone and external sensor limitations.
- [ ] Establish appropriate reference measurements.
- [ ] Assess performance using synthetic or approved datasets.
- [ ] Evaluate signal preservation and processing artifacts.
- [ ] Validate candidate fetal-origin signal identification.
- [ ] Evaluate singleton and multiple pregnancy performance.
- [ ] Establish appropriate research consent and data protection.

SoundScope must not assume that noise reduction or source
separation produces a verified fetal signal.

A single microphone may not provide sufficient information
to distinguish overlapping acoustic sources reliably.

The presence or absence of recorded sounds must not be
interpreted as evidence of fetal well-being.

Personal baby labels are organizational metadata and must
remain separate from validated acoustic source attribution.

**Dependencies:** SS-003, SS-005, SS-007 where applicable,
SS-019, and SS-020.

## SS-019 — Multiple Pregnancy Support and Multi-Fetal Audio Processing

**Priority:** P1 — Core application and research functionality  
**Status:** Pregnancy architecture implemented; multi-fetal signal research pending

### Purpose

Ensure SoundScope supports singleton pregnancies, twins, triplets, and higher-order multiple pregnancies through an extensible patient, pregnancy, and fetal data architecture.

Investigate the feasibility of distinguishing potential fetal-origin acoustic signals from multiple babies within the same pregnancy.

### Patient Experience

- [x] Optional number of expected babies.
- [x] Support for unknown or unconfirmed pregnancy plurality.
- [x] Individual baby profiles.
- [x] Optional individual baby nicknames.
- [x] Shared pregnancy timeline.
- [ ] Individual baby observations.
- [x] Pregnancy-level and baby-specific audio memories.
- [ ] Multiple pregnancy support within My Growing Collection.
- [x] Previous pregnancy history.
- [ ] Sensitive management of changes in pregnancy status, including the loss of one baby in a multiple pregnancy.

### Data Architecture

- [x] Separate maternal and pregnancy profiles.
- [x] Support multiple baby profiles per pregnancy.
- [x] Persistent unique identifiers for each baby.
- [x] Associate personal recordings with one, multiple, or no baby profiles.
- [ ] Establish validated acoustic source attribution independently of personal labels.
- [x] Distinguish personal recording labels from validated source attribution.
- [x] Preserve pregnancy history and associated memories.
- [x] Migrate existing singleton profile information without data loss.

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
**Status:** Core pregnancy history and audio integration implemented and tested

### Purpose

Allow users to maintain a single SoundScope account across multiple pregnancies while preserving personal memories, wellness information, and pregnancy history.

Users should be able to begin a new pregnancy journey without deleting or overwriting information associated with previous pregnancies.

### Data Architecture

- [x] Support multiple pregnancy profiles within the local maternal profile.
- [ ] Associate pregnancy profiles with authenticated maternal accounts.
- [x] Assign persistent unique pregnancy identifiers.
- [x] Associate individual baby profiles with their respective pregnancies.
- [x] Associate audio recordings with pregnancy identifiers.
- [ ] Associate wellness logs and journal entries with pregnancy identifiers where applicable.
- [ ] Maintain pregnancy-specific preferences and status.
- [x] Preserve historical information during data migrations.
- [x] Support active and archived pregnancy profiles.

### Patient Experience

- [x] My Pregnancy History page.
- [x] Add a new pregnancy.
- [x] View current pregnancy.
- [x] View previous pregnancies.
- [x] Customize pregnancy names.
- [x] Archive pregnancy information.
- [x] Preserve previous audio memories.
- [ ] Preserve previous journal entries and wellness logs.
- [ ] Preserve milestone collections.
- [x] Filter My Memories by pregnancy and baby.
- [ ] Export individual pregnancy memories.
- [ ] Optional digital pregnancy scrapbook.
- [ ] Selectively delete pregnancy information.

### Emotional Well-Being and Accessibility

- [ ] Support sensitive pregnancy completion and loss controls.
- [x] Allow archiving without requiring a reason.
- [ ] Avoid automatic celebratory messages following pregnancy transitions.
- [ ] Stop pregnancy-related reminders when a pregnancy is archived.
- [ ] Allow users to hide archived pregnancies from their main dashboard.
- [ ] Require confirmation before permanently deleting information.
- [x] Preserve memories unless the user explicitly chooses to delete them.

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

### Implemented Lifecycle and Memory Features

- [x] Pause and resume pregnancy updates.
- [x] Complete pregnancies without requiring an outcome.
- [x] Restore archived pregnancies.
- [x] Reopen completed pregnancies with confirmation.
- [x] Restore pregnancy updates in a paused state.
- [x] Preserve existing pregnancy and baby identifiers.
- [x] Preserve audio associations during lifecycle changes.
- [x] View historical pregnancy recording counts.
- [x] View historical pregnancy favorite counts.
- [x] Open pregnancy-specific audio collections.
- [x] Open individual baby audio collections.
- [x] Refresh memory counts after returning from My Memories.
- [x] Access historical memories without restoring pregnancies.
- [ ] Integrate historical wellness and journal collections.
- [ ] Implement pregnancy-specific preference overrides.
- [ ] Implement secure pregnancy-specific export and deletion.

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
- 130 automated model and service tests previously passed.
- Final regression test confirmation pending.
- Additional widget and integration test coverage pending.
- 135 manual pregnancy architecture and audio integration checks passed.
- Permanent external audio import and format preservation pending.
- Audio source separation and attribution remain unvalidated.
- Pregnancy educational content requires accuracy review.
- Pregnancy-specific display preference overrides pending.
- Individual baby lifecycle and expected count semantics require refinement.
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
## SS-021 — Personalized Wellness Logging Experiences

**Priority:** P2  
**Status:** Planned  
**Dependencies:** SS-004 — Daily Wellness Log

### Objective

Allow users to personalize how they complete wellness check-ins based on their individual preferences, comfort levels, and accessibility needs.

### Planned Features

- Guided check-in with sequential wellness categories.
- Flexible check-in with expandable sections.
- Option to choose a logging experience each time.
- Persistent default logging preference.
- Customizable wellness categories.
- Individual category shortcuts for quick entries.
- Optional progress indicators.
- Consistent editing and review functionality across logging experiences.
- Accessibility support across all logging styles.

### Architecture Requirements

- Reuse the existing WellnessEntry model and WellnessStorageService.
- Preserve existing wellness entries when switching logging styles.
- Maintain current and historical pregnancy associations.
- Keep all wellness questions optional.
- Preserve the distinction between unanswered questions and explicitly reported responses.
- Avoid duplicate storage systems or unnecessary data migrations.

### Implementation Plan

- Version 1: Guided wellness check-in.
- Version 2: Flexible expandable check-in.
- Version 3: Personalized logging preferences and selection between experiences.

### Acceptance Criteria

Users can switch between supported logging experiences without losing previously saved information. All logging experiences maintain consistent validation, privacy protections, and persistent storage.
---

## Expanded Research Infrastructure Backlog

| ID | Feature | Priority | Status |
|---|---|---|---|
| SS022 | Environmental measurement models | P1 | Planned |
| SS023 | Environmental sensor registration | P1 | Planned |
| SS024 | Environmental data provider interface | P1 | Planned |
| SS025 | Simulated environmental data provider | P1 | Planned |
| SS026 | Environmental CSV and JSON imports | P1 | Planned |
| SS027 | Ellona API adapter | P1 | Feasibility pending |
| SS028 | Environmental exposure analysis | P2 | Planned |
| SS029 | Multimodal research sessions | P1 | Planned |
| SS030 | Cross-sensor timestamp synchronization | P1 | Planned |
| SS031 | Dedicated researcher web portal | P1 | Planned |
| SS032 | Research study management | P1 | Planned |
| SS033 | Research participant management | P1 | Planned |
| SS034 | Research consent management | P0 | Planned |
| SS035 | Secure research database | P0 | Planned |
| SS036 | Role-based research access controls | P0 | Planned |
| SS037 | Research audit logging | P0 | Planned |
| SS038 | Acoustic experiment management | P1 | Planned |
| SS039 | Multimodal research visualization | P2 | Planned |
| SS040 | Controlled research data exports | P1 | Planned |
| SS041 | Patient interface simplification | P2 | Planned |
| SS042 | Research data quality assessment | P1 | Planned |
| SS043 | Research annotation and labeling | P1 | Planned |
| SS044 | Research retention and withdrawal controls | P0 | Planned |
| SS045 | Legacy UI and logging security review | P1 | Planned |

### Priority definitions

- P0: Security, privacy, consent, or research deployment blocker
- P1: Core research functionality
- P2: Enhancement or secondary functionality

### Development checkpoint

Digital audio filtering foundation completed.

Verification:
- Flutter regression tests: 992 passed
- Numerical audio filtering checks: 79 passed
- Analyzer errors: 0
- Analyzer warnings: 0
- Informational lint findings: 24

Ellona hardware capabilities and API access remain
unverified. Initial development will use synthetic data.

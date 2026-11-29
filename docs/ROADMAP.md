# SoundScope — Development Roadmap

**Project:** SoundScope  
**Developer:** Dae’Onna Butler  
**Development branch:** `soundscope-v2`  
**Last updated:** November 29, 2026  
**Status:** Active development

## Project Overview

SoundScope is a maternal wellness and research application designed to improve healthcare accessibility, support the pregnancy experience, and facilitate research into maternal and infant health disparities.

The application aims to combine accessible audio monitoring, maternal wellness tracking, environmental monitoring, digital phenotyping, and location-based healthcare resources within a unified platform.

## Development Principles

- Functionality before advanced visual design.
- Modular and reusable application architecture.
- Patient-centered and accessible interfaces.
- Privacy and security by design.
- Informed consent and participant autonomy.
- Research data integrity and reproducibility.
- Continuous testing throughout development.
- Clear separation between personal wellness features and research data collection.

## Phase 1 — Application Foundation

**Status: Complete for the current prototype**

- [x] Restore original Flutter application.
- [x] Establish GitHub development branch.
- [x] Update Flutter compatibility.
- [x] Configure iOS physical device deployment.
- [x] Establish global application theme.
- [x] Implement shared navigation.
- [x] Establish modular project structure.
- [x] Implement audio recording and playback.
- [x] Implement persistent audio recording storage.
- [x] Implement My Memories library.
- [x] Add recording names, timestamps, notes, and favorites.
- [x] Add recording search, filtering, editing, and deletion.

## Phase 2 — Core Patient Functionality

**Status:** Core prototype functionality implemented and tested

### Profile

- [x] Create shared patient profile model.
- [x] Create pregnancy calculation utility.
- [x] Implement and test persistent profile storage.
- [x] Implement and test editable profile information.
- [x] Add estimated due date management.
- [x] Add preferred name and baby nickname.
- [x] Display estimated gestational age.
- [ ] Implement basic application settings.

### Home

- [ ] Personalized greeting.
- [ ] Pregnancy progress overview.
- [ ] Daily wellness summary.
- [ ] Quick access to audio memories.
- [ ] Quick access to daily check-ins.
- [ ] Future Care Finder access.

### Daily Log

- [ ] Daily wellness check-ins.
- [ ] Mood tracking.
- [ ] Symptom tracking.
- [ ] Sleep tracking.
- [ ] Energy level tracking.
- [ ] Personal journal.
- [ ] Historical entries.

### Insights

- [ ] Pregnancy progress dashboard.
- [ ] My Memories integration.
- [ ] Wellness history.
- [ ] Data visualizations.
- [ ] Weekly and monthly summaries.

### Messages

- [ ] Functional messaging interface.
- [ ] Conversation management.
- [ ] Secure messaging following backend implementation.

### Pregnancy Tracker

- [ ] Estimated pregnancy week and day.
- [ ] Trimester tracking.
- [ ] Estimated due date countdown.
- [ ] Weekly developmental information.
- [ ] Pregnancy milestone tracking.
- [ ] Support for pregnancy completion and changes in pregnancy status.

## Phase 3 — Authentication, Security, and Privacy

**Status: Planned**

- [ ] Secure user registration.
- [ ] Account authentication.
- [ ] Password recovery.
- [ ] Secure logout.
- [ ] Participant identification.
- [ ] Account-specific data isolation.
- [ ] Encrypted sensitive data storage.
- [ ] Secure data transmission.
- [ ] Research consent management.
- [ ] Permission management.
- [ ] Research participation controls.
- [ ] Data export and deletion.
- [ ] Researcher access authorization.
- [ ] Privacy policy and data retention policies.
- [ ] Security and regulatory requirements assessment.

No real participant information should be collected until appropriate security, consent, and research approval requirements are satisfied.

## Phase 4 — Monitoring and Research Services

**Status: Planned**

### Location Services

- [ ] GPS integration.
- [ ] Location permission management.
- [ ] Foreground location services.
- [ ] Consented background location collection.
- [ ] Location accuracy management.
- [ ] Offline data handling.

### Activity Monitoring

- [ ] Accelerometer integration.
- [ ] Movement data collection.
- [ ] Activity pattern analysis.
- [ ] Battery optimization.

### Environmental Monitoring

- [ ] Ellona integration feasibility assessment.
- [ ] Environmental data retrieval.
- [ ] Location and timestamp synchronization.
- [ ] Environmental exposure analysis.

### Digital Phenotyping

- [ ] Beiwe integration feasibility assessment.
- [ ] Passive data collection.
- [ ] Participant consent controls.
- [ ] Data synchronization.
- [ ] Research data quality assessment.

### Audio Monitoring

- [ ] Actual audio waveform visualization.
- [ ] Audio signal processing.
- [ ] Audio quality assessment.
- [ ] Research validation of fetal audio monitoring.
- [ ] Secure research audio storage.

## Phase 5 — Healthcare Accessibility

**Status: Planned**

### My Insurance

- [ ] Insurance provider and plan information.
- [ ] Primary and secondary insurance.
- [ ] Secure digital insurance card storage.
- [ ] Insurance contact information.
- [ ] Provider directory integration.

### Care Finder

- [ ] GPS-based healthcare facility discovery.
- [ ] Manual location search.
- [ ] Nearby hospitals and emergency departments.
- [ ] OB-GYN and maternity care discovery.
- [ ] Insurance network filtering.
- [ ] Network verification and confirmation.
- [ ] Facility contact information.
- [ ] Navigation and directions.
- [ ] Saved healthcare facilities.

### Travel Mode

- [ ] Destination-based healthcare searches.
- [ ] Out-of-state healthcare resources.
- [ ] Travel-related insurance information.
- [ ] Saved destination healthcare facilities.
- [ ] Offline emergency information.
- [ ] International travel feasibility assessment.

### Emergency Assistance

- [ ] Quick access to emergency services.
- [ ] Emergency contact management.
- [ ] Nearby emergency departments.
- [ ] Maternity and labor and delivery resources.
- [ ] Location-appropriate emergency numbers.
- [ ] Emergency access regardless of insurance network.

## Phase 6 — Research Infrastructure

**Status: Planned**

- [ ] Research database.
- [ ] Secure research data synchronization.
- [ ] Standardized data formats.
- [ ] Participant data pseudonymization.
- [ ] Researcher dashboard.
- [ ] Data quality monitoring.
- [ ] Research data export.
- [ ] Longitudinal analysis support.
- [ ] Audit logging.
- [ ] Research protocol and ethics compliance.

## Phase 7 — Design and Personalization

**Status: Planned**

- [ ] Personalized color palettes.
- [ ] Lavender theme.
- [ ] Blush Pink theme.
- [ ] Baby Blue theme.
- [ ] Sage Green theme.
- [ ] Honey & Cream theme.
- [ ] Peach Blossom theme.
- [ ] Ocean theme.
- [ ] Earth Tones theme.
- [ ] Light, dark, and system appearance.
- [ ] Accessibility settings.
- [ ] Custom illustrations.
- [ ] Animated SoundScope opening screen.
- [ ] Pregnancy fruit and vegetable illustrations.
- [ ] Pregnancy-themed loading animations.
- [ ] Reduced-motion support.
- [ ] Refined page transitions.
- [ ] Consistent typography and reusable components.

## Phase 8 — Testing and Deployment

**Status: Planned**

- [ ] iOS compatibility testing.
- [ ] Android compatibility testing.
- [ ] Automated unit testing.
- [ ] Widget and integration testing.
- [ ] Background monitoring reliability.
- [ ] Battery consumption testing.
- [ ] Offline functionality testing.
- [ ] Security testing.
- [ ] Accessibility testing.
- [ ] User experience testing.
- [ ] Research validation.
- [ ] Deployment preparation.

## Development Workflow

1. Define feature requirements.
2. Establish data models and services.
3. Implement functional interfaces.
4. Format and analyze code.
5. Test on physical devices.
6. Resolve issues and document limitations.
7. Commit and push completed milestones.
8. Refine visual design.

## Important Limitations

SoundScope is currently a development prototype. It is not a validated medical device and should not be used to diagnose medical conditions, assess fetal health, or replace professional healthcare.

All research integrations, insurance verification systems, and clinical monitoring capabilities require additional feasibility assessment, validation, and appropriate approvals.

**Testing results — November 29, 2026**

- All 19 manual functionality tests passed.
- All five related Dart files passed Flutter analysis.
- Persistent profile storage verified on physical iPhone.
- Pregnancy calculations and due date updates verified.
- Local profile deletion verified.
- Existing audio memories remain unaffected.

**Remaining work**

- Connect shared profile information to Home and Insights.
- Implement secure account-specific storage.
- Add automated unit and integration tests.
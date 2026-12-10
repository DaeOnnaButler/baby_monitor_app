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

## Phase 2A — Extensible Pregnancy Architecture

**Status:** Core prototype implementation and physical device testing complete

### Maternal and Pregnancy Data Architecture

- [x] Separate maternal information from pregnancy profiles.
- [x] Establish persistent unique pregnancy identifiers.
- [x] Establish persistent unique baby identifiers.
- [x] Support singleton and multiple pregnancies.
- [x] Support unknown or unconfirmed pregnancy plurality.
- [x] Implement individual baby profiles and nicknames.
- [x] Implement persistent pregnancy storage.
- [x] Implement atomic pregnancy storage updates.
- [x] Implement shared pregnancy state notifications.
- [x] Implement legacy pregnancy information migration.
- [x] Preserve existing personal information and audio memories.

### Pregnancy Management and History

- [x] Create and manage pregnancy profiles.
- [x] Add a new pregnancy without deleting previous pregnancies.
- [x] Customize pregnancy names and due dates.
- [x] Manage expected baby counts.
- [x] Support active, paused, completed, and archived statuses.
- [x] Pause and resume pregnancy updates.
- [x] Archive pregnancies without requiring a reason.
- [x] View historical pregnancies.
- [x] Restore archived pregnancies.
- [x] Reopen completed pregnancies with confirmation.
- [x] Restore pregnancies in a paused state.
- [x] Preserve existing identifiers during lifecycle changes.
- [x] Preserve audio memories during pregnancy transitions.

### Pregnancy Tracker and Patient Preferences

- [x] Integrate shared pregnancy information with Home.
- [x] Integrate shared pregnancy information with Profile.
- [x] Integrate pregnancy architecture with Pregnancy Tracker.
- [x] Display estimated pregnancy week and trimester.
- [x] Display estimated due date countdown.
- [x] Provide weekly educational information.
- [x] Provide illustrative weekly size comparisons.
- [x] Include developmental variability statements.
- [x] Allow users to hide size comparisons.
- [x] Allow users to hide developmental information.
- [x] Allow users to hide pregnancy progress.
- [x] Persist pregnancy display preferences.
- [x] Synchronize preferences across supported pages.
- [ ] Implement weekly collectible keepsakes.
- [ ] Implement pregnancy-specific preference overrides.
- [ ] Complete medical and educational content review.
- [ ] Expand sensitive individual baby status controls.

### Pregnancy-Specific Audio Memories

- [x] Associate recordings with pregnancy identifiers.
- [x] Associate recordings with one or multiple baby profiles.
- [x] Support pregnancy-only recordings.
- [x] Support unassigned recordings.
- [x] Preserve backward compatibility with legacy recordings.
- [x] Add pregnancy selection to the save recording dialog.
- [x] Add optional baby associations to the save dialog.
- [x] Capture the current pregnancy suggestion when recording begins.
- [x] Filter My Memories by pregnancy.
- [x] Filter My Memories by baby profile.
- [x] Combine favorites with pregnancy and baby filters.
- [x] Search recordings using pregnancy and baby names.
- [x] Assign and reassign existing recordings.
- [x] Remove recording associations without deleting audio.
- [x] Preserve recording identity, notes, and favorite status.
- [x] Display pregnancy-specific recording and favorite counts.
- [x] Display individual baby recording and favorite counts.
- [x] Open filtered audio collections from Pregnancy History.
- [x] Refresh counts after returning from My Memories.
- [x] Access historical memories without restoring pregnancies.
- [x] Distinguish personal memory labels from acoustic source attribution.

### Testing and Verification

- [x] 130 automated model and service tests previously passed.
- [x] 38 pregnancy management device checks passed.
- [x] 18 pregnancy restoration device checks passed.
- [x] 22 Audio Monitor device checks passed.
- [x] 33 My Memories device checks passed.
- [x] 24 Pregnancy History audio integration checks passed.
- [ ] Confirm final full regression test results.
- [ ] Expand automated widget and integration testing.
- [ ] Complete final GitHub milestone checkpoint.

A total of 135 manual device checks passed across the five
pregnancy architecture and audio integration testing sessions.

These results establish prototype functionality, not clinical
validation, production security, or medical device readiness.

### Remaining Longitudinal Features

- [ ] Pregnancy-specific wellness logs.
- [ ] Pregnancy-specific journal entries.
- [ ] Historical wellness collections.
- [ ] Pregnancy milestone collections.
- [ ] Digital pregnancy scrapbook.
- [ ] Pregnancy-specific data export.
- [ ] Secure account-specific storage.
- [ ] Pregnancy-specific research consent.

## Phase 2B — Core Patient Functionality

**Status:** In development — Daily Wellness Log is next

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

- [x] Personalized greeting.
- [x] Pregnancy progress overview.
- [ ] Daily wellness summary.
- [x] Quick access to audio memories.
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

- [x] Estimated pregnancy week and day.
- [x] Trimester tracking.
- [x] Estimated due date countdown.
- [x] Weekly developmental information.
- [ ] Pregnancy milestone tracking.
- [ ] Support for pregnancy completion and changes in pregnancy status.

## Phase 3 — Advanced Audio Acquisition and Fetal Signal Processing

**Status:** Planned — core research and development priority

### Audio Acquisition

- [x] Basic in-app audio recording and playback.
- [x] Basic external audio file selection and playback.
- [ ] Define supported audio formats and acquisition requirements.
- [ ] Implement permanent external audio file import.
- [ ] Preserve original audio formats and metadata.
- [ ] Evaluate phone microphone acquisition limitations.
- [ ] Investigate external fetal monitoring devices.
- [ ] Evaluate wired, wireless, and file-based device integration.
- [ ] Investigate synchronized multichannel audio acquisition.
- [ ] Record sensor configuration and acquisition metadata.

### Audio Processing

- [ ] Establish an experimental audio processing pipeline.
- [ ] Investigate environmental noise reduction.
- [ ] Investigate maternal physiological sound interference.
- [ ] Investigate maternal digestive sound interference.
- [ ] Investigate movement and sensor handling artifacts.
- [ ] Investigate candidate fetal movement signal isolation.
- [ ] Assess fetal cardiac signal feasibility.
- [ ] Evaluate bandpass filtering.
- [ ] Evaluate spectral subtraction and adaptive filtering.
- [ ] Evaluate wavelet and time-frequency methods.
- [ ] Evaluate machine learning source separation.
- [ ] Investigate accelerometer-assisted artifact reduction.
- [ ] Investigate multi-fetal acoustic source separation.
- [ ] Estimate recording quality and attribution uncertainty.

### Audio Studio

- [ ] Actual audio waveform visualization.
- [ ] Spectrogram visualization.
- [ ] Original and processed audio playback.
- [ ] Residual signal playback.
- [ ] Experimental processing controls.
- [ ] Signal annotations.
- [ ] Audio quality indicators.
- [ ] Preserve original recordings without modification.
- [ ] Store processed recordings separately.
- [ ] Record processing parameters and algorithm versions.
- [ ] Integrate appropriate processed audio with My Memories.

### Research Validation and Safety

- [ ] Establish appropriate reference measurements.
- [ ] Evaluate performance using synthetic or approved datasets.
- [ ] Assess signal preservation and processing artifacts.
- [ ] Assess singleton and multiple pregnancy performance.
- [ ] Validate candidate fetal-origin signal identification.
- [ ] Validate source attribution uncertainty.
- [ ] Establish reproducible processing workflows.
- [ ] Implement secure research audio storage.

SoundScope must not claim that a recorded or processed sound
originates from a fetus without appropriate validation.

Personal pregnancy and baby labels are organizational metadata,
not evidence of acoustic source identity.

Audio feasibility research may proceed using synthetic or
appropriately authorized datasets. Real participant collection
requires appropriate security, consent, and research approvals.

## Phase 4 — Authentication, Security, and Privacy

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

## Phase 5 — Monitoring and Research Services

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

### Audio Monitoring Coordination

Advanced audio acquisition and processing are managed in Phase 3.

- [ ] Synchronize audio and environmental measurements.
- [ ] Synchronize audio and accelerometer measurements.
- [ ] Integrate approved research audio collection workflows.
- [ ] Maintain independent personal and research audio storage.

## Phase 6 — Healthcare Accessibility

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

## Phase 7 — Research Infrastructure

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

## Phase 8 — Design and Personalization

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

## Phase 9 — Testing and Deployment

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

---

## v2.7 — Digital Audio Filtering Foundation

### Completed capabilities

- Digital filter configuration and validation
- Stable biquad filter coefficients
- Low-pass and high-pass filtering
- Band-pass and notch filtering
- Cascaded second-order-section filtering
- Streaming multichannel audio processing
- Independent filter states for each audio channel
- PCM WAV generation at 16, 24, and 32 bits
- Original recording preservation
- SHA-256 file integrity verification
- Processing provenance and reproducibility
- Sample-level original-versus-processed comparison
- Frequency spectrum and band power comparison
- Consolidated research comparison results
- Structured JSON experiment metadata

### Verification results

- 992 of 992 Flutter regression tests passed
- 79 of 79 numerical verification checks passed
- Zero analyzer errors
- Zero analyzer warnings
- 24 informational lint findings in existing UI files

These results establish software and numerical correctness
for the tested scenarios, not clinical validity.

### Revised development strategy

SoundScope development will proceed through parallel
research workstreams rather than a strictly sequential
implementation schedule.

#### Workstream A — Acoustic Research

- Step 44: Digital audio filtering — completed
- Step 45: Environmental noise reduction
- Step 46: Maternal acoustic interference reduction
- Step 47: Experimental fetal acoustic source separation
- Step 48: Original and processed playback comparison
- Step 49: Audio quality assessment
- Step 50: Scientific validation framework

Steps 45–50 are temporarily deferred while environmental
and passive monitoring foundations are developed.

#### Workstream B — Environmental Research

- Step 51: Ellona integration feasibility
- Environmental measurement models
- Environmental sensor registration
- Environmental data provider interfaces
- Simulated environmental measurements
- CSV and JSON environmental data imports
- Vendor API integration, subject to access
- Environmental exposure analysis

#### Workstream C — Passive Monitoring

- Step 52: Beiwe integration feasibility
- Step 53: GPS and accelerometer integration
- Sensor permissions and participant controls
- Configurable data collection
- Battery and resource management

#### Workstream D — Multimodal Research

- Step 54: Multimodal data synchronization
- Research session identifiers
- Timestamp normalization
- Clock synchronization and uncertainty
- Missing data and quality indicators
- Cross-modality research analysis

#### Workstream E — Researcher Portal

- Dedicated researcher-facing web application
- Study and participant management
- Research consent management
- Environmental sensor management
- Advanced acoustic analysis
- Multimodal data visualization
- Experiment reproducibility
- Controlled research data exports
- Secure research database
- Role-based access controls and audit logging

The patient-facing application will prioritize simplicity
and accessibility while the researcher portal will provide
advanced scientific analysis and study management.

### Immediate development order

1. Complete the v2.7 GitHub checkpoint.
2. Begin Step 51 — Ellona environmental monitoring.
3. Begin Step 52 — Beiwe feasibility.
4. Develop GPS and accelerometer infrastructure.
5. Resume advanced acoustic research.
6. Establish multimodal synchronization.
7. Develop the dedicated researcher portal.

### Research safety and privacy requirements

No real participant data will be collected until appropriate
security infrastructure, informed consent, research approvals,
data governance, and access controls are established.

Personal recordings and research recordings must remain
logically separated.

Environmental and passive monitoring must be transparent,
consent-controlled, and configurable by participants.

Experimental acoustic analysis must not be represented as
clinically validated fetal monitoring.

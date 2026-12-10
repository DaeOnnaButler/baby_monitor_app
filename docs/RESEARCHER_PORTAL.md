# SoundScope Researcher Portal

## Status

Proposed architecture. Implementation pending.

## Purpose

The SoundScope Researcher Portal will provide a dedicated
environment for scientific research, study management,
multimodal data collection, and reproducible analysis.

Separating the researcher experience from the patient
application will reduce interface complexity for everyday
users while supporting advanced research workflows.

## Patient Application

The patient-facing application will prioritize:

- Pregnancy tracking
- Personal audio recordings
- Pregnancy memories
- Daily wellness logging
- Personal insights
- Healthcare communication
- Research participation preferences
- Transparent sensor collection controls
- Consent and privacy management

Advanced scientific tools will not be required for ordinary
patient interactions.

## Researcher Portal

### Study Management

- Create and manage research studies
- Define collection protocols
- Configure study-specific sensor requirements
- Manage study versions
- Track research approvals
- Manage authorized research personnel

### Participant Management

- Pseudonymous participant identifiers
- Study enrollment
- Consent status and consent version
- Pregnancy-specific research associations
- Participant withdrawal workflows
- Data collection status
- Data completeness indicators

### Acoustic Research Laboratory

- Original audio inspection
- Waveform visualization
- Spectrogram visualization
- Frequency spectrum analysis
- Frequency band analysis
- Configurable digital filtering
- Original and processed audio comparison
- Experimental noise reduction
- Experimental source separation
- Research annotations
- Algorithm version tracking
- Experiment reproducibility

### Environmental Monitoring

- Environmental sensor registration
- Ellona integration
- Environmental measurement visualization
- Acoustic exposure analysis
- Environmental exposure timelines
- Sensor calibration metadata
- Missing data indicators
- Device connectivity status

### Passive Monitoring

- Beiwe integration feasibility
- GPS data collection
- Accelerometer data collection
- Configurable sampling schedules
- Sensor availability indicators
- Participant-controlled permissions

### Multimodal Research

- Synchronized research sessions
- Acoustic and environmental comparisons
- Acoustic and movement comparisons
- Environmental exposure analysis
- Temporal and spatial analysis
- Cross-modality quality assessment
- Research annotation and labeling

## Proposed Research Data Architecture

Study
  -> Participant
    -> Enrollment and consent records
    -> Research pregnancy association
      -> Research session
        -> Acoustic recordings
        -> Environmental measurements
        -> Motion measurements
        -> Location measurements
        -> Research-authorized wellness observations
        -> Research annotations
        -> Processing experiments

Only data explicitly authorized for research collection
may enter the research data infrastructure.

Personal recordings and wellness entries must not be
automatically included in research datasets.

## Data Provenance

Research records should retain applicable metadata:

- Pseudonymous participant identifier
- Study identifier
- Research session identifier
- Sensor or device identifier
- Measurement timestamp
- Timestamp uncertainty
- Collection method
- Measurement units
- Calibration information
- Data quality indicators
- Processing configuration
- Algorithm version
- Source and derivative checksums
- Consent version

## Security Requirements

Before real participant data collection:

- Secure authentication
- Server-enforced role-based authorization
- Encryption in transit
- Encryption at rest
- Separation of identifying information
- Secure credential management
- Audit logging
- Consent enforcement
- Data retention policies
- Participant withdrawal workflows
- Controlled data exports
- Research approval and governance review

Removing names or local file paths does not automatically
make research data anonymous.

## Proposed Technology Direction

Patient application:
- Flutter and Dart

Researcher portal:
- Dedicated web application
- Framework selection pending

Research backend:
- Authenticated API
- Structured research database
- Secure audio and sensor object storage
- Background processing infrastructure
- Reproducible research analysis services

Specific backend, hosting, database, and web framework
choices will be evaluated before implementation.

## Clinical Limitations

SoundScope remains an experimental research platform.

Audio filtering and source separation are not established
methods for assessing fetal health within this application.

The platform must not claim clinical monitoring capability
without appropriate scientific and clinical validation.

# BigFoot — Hiking & Outdoor Adventure Tracker

## Project Overview

BigFoot is an mobile application designed to help hikers organize trails, record outdoor adventures, monitor hiking progress, review completed hikes, earn achievements, and receive personalized trail recommendations.

- **Developer:** Deborah Maignan
- **University:** Georgia State University
- **Platform tested:** Android
- **Development framework:** Flutter and Dart

## Project Objectives

The application demonstrates:

- Responsive Flutter user interfaces.
- Reusable StatelessWidget and StatefulWidget.
- State management and user interaction.
- SQLite relational database operations.
- GPS-based activity tracking.
- Offline data persistence and restoration.
- Rule-based intelligent recommendations.

## Main Features

### 1. Dashboard and Trail Management

The dashboard provides an overview of the user's hiking activity, including:

- Number of saved trails.
- Number of completed hikes.
- Total hiking distance.
- Total elevation gain.

### 2. GPS Hike Tracker

The hike tracker allows users to select a saved trail and record their hiking activity using GPS location updates.

- Elapsed hiking time.
- Distance traveled in miles.
- Estimated elevation gain in feet.
- Start, Pause, Resume, Finish, and Reset controls.

### 3. Hiking History and Reviews

Completed hiking sessions are stored in the local SQLite database.

- View previously completed hikes.
- Review recorded distance, duration, and elevation.
- Add and update written reviews.
- Assign a rating from one to five stars.
- Delete completed hiking records.

### 4. Achievement System

BigFoot rewards users for reaching predefined hiking milestones.

| Achievement | Unlock requirement |
|---|---|
| First Adventure | Complete one hike |
| Mile Explorer | Accumulate at least five miles |
| Mountain Climber | Accumulate at least 1,000 feet of elevation gain |
| Trail Explorer | Complete hikes on three different trails |
| BigFoot Legend | Complete ten hikes |


### 5. Profile and Settings

The settings screen allows users to personalize their hiking experience, include:

- Adventurer name.
- Experience level.
- Preferred trail difficulty.
- Available hiking time.
- Preference to avoid wet trails.
- Profile privacy preference.
- Optional emergency contact information.


### 6. AI Trail Recommendations

BigFoot includes a local rule-based recommendation engine that evaluates saved trails using the user's preferences.

The recommendation engine considers:

- Hiking experience.
- Preferred difficulty.
- Available time.
- Trail conditions.
- Preference to avoid wet trails.

### 7. Offline Trail Maps

BigFoot includes a bounded offline map collection containing three illustrative trail maps:

- Stone Mountain Loop.
- Lake Trail.
- Pine Ridge Trail.

## Application Screens

| Screen | Responsibility |
|---|---|
| Dashboard | Trail catalog, filtering, and aggregate statistics |
| Trail Form | Create and edit trail records |
| Hike Tracker | GPS tracking and active hiking sessions |
| History and Activity | Completed hikes, reviews, and achievements |
| Settings | Local profile and user preferences |
| Recommendation | Intelligent trail ranking and explanations |
| Offline Map | Display bundled trail maps |
| Hike Review | Edit completed hike ratings and notes |

The five primary screens are accessible through the application's bottom navigation bar. Supporting screens are opened through navigation routes.

## CRUD Operations

| Operation | Trails | Hiking Records |
|---|---|---|
| Create | Add a new trail | Finish a tracked hike |
| Read | Display saved trails | Display hiking history |
| Update | Edit trail information | Update rating and review |
| Delete | Remove a trail | Remove a completed hike |

The database helper also calculates aggregate values using SQL COUNT and SUM operations.

These aggregates are displayed on the dashboard and refreshed when relevant application screens are revisited

## AI Recommendation Method

The recommendation system uses deterministic filtering and weighted scoring rather than a trained machine learning model.

Hard Constraints

Trails are excluded when:

- Their difficulty exceeds the user's experience level.
- Their estimated duration exceeds the available hiking time.
- Their condition is hazardous.
- Their condition is wet and the user has selected the avoid-wet-trails preference.
- Required trail data is invalid.

## Weighted Scoring

Eligible trails receive scores using the following criteria:

| Criterion | Maximum points |
| --- | --- |
| Experience compatibility | 35 |
| Preferred difficulty | 25 |
| Available time compatibility | 25 |
| Trail condition | 15 |
| Total | 100 |

## Build the Android APK

From the project root, execute:

flutter build apk --release

The expected release APK location is:

build/app/outputs/flutter-apk/app-release.apk

If release signing or another build configuration prevents the release build, a debug APK can be generated using:

flutter build apk --debug

The expected debug APK location is:

build/app/outputs/flutter-apk/app-debug.apk


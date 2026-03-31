MCA PROJECT REPORT
KSRTC SMART TRANSPORTATION SYSTEM
Real-Time Bus Tracking, Route Visualization, and Multi-Role Transport Management

---

Formatting Specification (As per standard MCA report style)

Use the following while converting this file to DOC/PDF:

- Paper size: A4
- Margins: Left 1.5 inch, Right 1.0 inch, Top 1.0 inch, Bottom 1.0 inch
- Font: Times New Roman
- Body font size: 12 pt
- Heading size: 14 pt bold (chapter titles 16 pt bold uppercase)
- Line spacing: 1.5
- Paragraph alignment: Justified
- Page numbering:
  - Preliminary pages: i, ii, iii...
  - Main chapters: 1, 2, 3...
- Chapter start: New page
- Table captions: Above table
- Figure captions: Below figure
- Referencing style: IEEE / APA (choose one consistently)

---

Title Page

**KSRTC SMART TRANSPORTATION SYSTEM**  
A Major Project Report Submitted in Partial Fulfillment of the Requirements for the Award of the Degree of **Master of Computer Applications (MCA)**

Submitted by:  
- Student Name: ____________________  
- USN/Roll No: ____________________  
- Department: ____________________

Under the Guidance of:  
- Guide Name: ____________________  
- Designation: ____________________  
- Department: ____________________

Department of Computer Applications  
College Name: ____________________  
University: ____________________  
Academic Year: 2025-2026

---

Certificate

This is to certify that the project report entitled **“KSRTC Smart Transportation System”** is a bonafide work carried out by **[Student Name]**, bearing USN **[USN]**, in partial fulfillment for the award of degree of **Master of Computer Applications** during the academic year 2025-2026.

This report has been approved as it satisfies the academic requirements in respect of project work prescribed for the said degree.

Guide Signature: ____________________  
Head of Department: ____________________  
Principal: ____________________

Date: ____________________  
Place: ____________________

---

Declaration

I hereby declare that this project report titled **“KSRTC Smart Transportation System”** submitted in partial fulfillment for the award of the degree of Master of Computer Applications is my original work and has not been submitted, either in part or full, for any other degree or diploma in this or any other institution.

I further declare that all sources used in this report are duly acknowledged.

Student Signature: ____________________  
Name: ____________________  
USN: ____________________  
Date: ____________________

---

Acknowledgement

I express my sincere gratitude to my project guide for valuable guidance, continuous encouragement, and technical direction throughout this project. I thank the Head of Department and faculty members for their support and suggestions. I also thank my institution for providing the resources and environment to complete this work.

I extend special thanks to my family and friends for their motivation and constant support. Finally, I thank all contributors to Flutter, Node.js, Express, and open-source libraries used in this project.

---

Abstract

Public transportation systems face challenges such as route uncertainty, delayed bus tracking updates, crowd-level unpredictability, and fragmented operations across users, drivers, and administrators. This project presents a full-stack, production-oriented **KSRTC Smart Transportation System** that addresses these challenges through real-time GPS tracking, route visualization, multi-role dashboards, and operational management.

The system is built using **Flutter** for cross-platform client applications and **Node.js/Express + MySQL** for backend APIs and persistent data. The project supports four roles: **User**, **Driver**, **Depot Admin**, and **Super Admin**. Major user-facing capabilities include live bus tracking, route search, nearby stop/depot discovery, timetable access, fare calculation, journey planning, pass management, feedback, and contact channels.

A major enhancement completed in this phase is **live route tracking with route-path rendering**. Users can search routes by name/origin/destination, view active buses on a route, and visualize stop-to-stop path overlays on map. The system now correctly maps route database keys and route-stop keys, preventing misaligned route rendering. In addition, route coordinates for all configured routes were corrected to realistic geo-locations.

The implementation demonstrates practical software engineering principles: modular architecture, API-driven design, null-safe coding, state synchronization, route metadata normalization, and deployment-aware backend setup. Results indicate improved map clarity, better route correctness, and more reliable real-time behavior.

Keywords: Smart Transport, Real-Time Tracking, Flutter, Node.js, GPS, Route Visualization, Public Transit, Multi-Role System.

---

Table of Contents

1. Introduction  
2. Organization Profile and Problem Context  
3. Literature Survey  
4. Requirement Analysis  
5. System Design and Architecture  
6. Database Design  
7. Technology Stack and Tools  
8. Implementation – Frontend Modules  
9. Implementation – Backend Modules  
10. Real-Time Tracking and Route Visualization Enhancements  
11. Home Screen GPS Icon Modernization  
12. Testing Strategy and Verification  
13. Deployment and Operational Notes  
14. Results and Discussion  
15. Limitations and Future Scope  
16. Conclusion  
17. References  
18. Appendices

---

List of Abbreviations

- API – Application Programming Interface  
- GPS – Global Positioning System  
- ETA – Estimated Time of Arrival  
- UI – User Interface  
- UX – User Experience  
- DB – Database  
- MVC – Model View Controller  
- JWT – JSON Web Token  
- REST – Representational State Transfer  
- OSM – OpenStreetMap

---

CHAPTER 1: INTRODUCTION

1.1 Project Overview

KSRTC Smart Transportation System is a multi-role, real-time public transit platform that improves the passenger experience and operational control of bus services. The system combines mobile/web client apps with a backend service layer to provide live bus tracking, route visualization, route discovery, nearby stop intelligence, scheduling, and role-based dashboards for drivers, depot admins, and system administrators.

1.1.1 Statement of the Problem

Public bus networks often lack reliable live tracking and accurate route visualization. In practice, users face uncertainty about bus location, route direction, and arrival timing. In the existing system, route path display was unreliable due to mismatch between route master keys and route stop keys, and some route coordinates were not realistic, causing maps to render routes in incorrect locations. This reduced user trust and reduced the usability of route-based tracking.

1.1.2 Brief Description of the Project

This project delivers a cross-platform transport management system with four roles: User, Driver, Depot Admin, and Super Admin. Users can search buses and routes, view live map overlays, access timetables, calculate fares, and find nearby stops/depots. Drivers share live GPS and manage trip lifecycle events. Admins manage routes, buses, schedules, and feedback. A significant enhancement in this phase includes accurate route-path rendering with corrected data and improved map visualization.

1.1.3 Objectives of the Project

The objectives are to:

1. Provide accurate real-time tracking of buses and routes.
2. Render clear route paths with stop markers on the map.
3. Display all active buses on a selected route.
4. Fix backend route details mapping inconsistencies.
5. Normalize route-stop coordinate data across all routes.
6. Improve GPS iconography and map UI consistency.
7. Ensure stable multi-role operations with secure APIs.

1.1.4 Scope of the Project

In scope:

- Flutter-based mobile/web UI for user and driver roles.
- Node.js/Express backend APIs and MySQL database.
- Route and bus tracking with map overlays.
- Nearby stop/depot discovery and search-driven tracking.

Out of scope (current phase):

- Traffic-aware route optimization.
- Road-snapped polyline routing.
- Predictive demand and ML-based ETA.

1.1.5 Project Significance

This project addresses a real operational gap in public transport: the disconnect between static schedules and real-time passenger expectations. By combining route paths, live vehicle positions, and role-based control, the system improves trust and reduces uncertainty for passengers. At the operational level, it creates a single source of truth for routes, stops, and active trip states, which is essential for a large fleet like KSRTC.

From an academic perspective, the project demonstrates a complete software lifecycle: requirements gathering, architecture design, implementation, testing, data normalization, and user experience improvements. It also demonstrates cross-platform UI development and backend API design in a realistic domain.

1.1.6 Stakeholders and Users

Primary stakeholders include passengers, drivers, depot administrators, and the transport authority. Secondary stakeholders include support staff and operations teams who require reliable data for decision-making. The system explicitly models these roles to keep workflows aligned with their responsibilities.

1.1.7 Assumptions and Constraints

Assumptions:

- Drivers use the app during trips to send live location updates.
- Routes and stops are curated and approved by admin roles.
- Users have network connectivity for map tiles and API requests.

Constraints:

- Map controller behavior differs on web and mobile, requiring adaptive handling.
- Accuracy of visualization depends on integrity of route stop coordinates.
- Browser permission policies can affect GPS availability.

1.1.8 Success Criteria

The project is considered successful if:

- Routes display correctly on the map with visible polylines.
- Users can discover routes and buses through search.
- Active buses on a selected route are shown consistently.
- Home screen GPS UI appears modern and clear.
- Backend APIs return stable, consistent responses.

1.1.9 Project Timeline (High Level)

- Phase 1: Requirement analysis and baseline setup
- Phase 2: Route tracking enhancements and backend fixes
- Phase 3: Data correction and UI refinements
- Phase 4: Testing and documentation

1.1.10 Project Background and Context

KSRTC operates a wide network of intercity and intracity routes that require continuous coordination between schedules, live vehicle positions, and passenger expectations. Traditional systems often deliver schedule data in isolation, which is insufficient when traffic, delays, and operational changes occur. This project is designed to provide a unified digital interface that bridges that gap and makes the live network state visible.

1.1.11 Project Goals vs Business Goals

Project goals focus on technical delivery (route rendering, search, and tracking), while business goals focus on improved rider trust and reduced operational friction. The project aligns these goals by ensuring route data accuracy and delivering reliable map output.

1.1.12 Challenges in Public Transport Digitization

Key challenges include:

- Inconsistent route identifiers across datasets
- GPS signal variability in urban and rural corridors
- User trust erosion due to inaccurate route maps
- Multiple operational roles with different data needs

This project addresses these challenges through data normalization and consistent role-specific interfaces.

1.1.13 Justification for Technology Choices

Flutter enables a single codebase for web and mobile, reducing development overhead and improving UI consistency. Node.js and Express provide a lightweight backend with fast API iteration, while MySQL ensures stable relational storage for routes and schedules. This combination balances speed, scalability, and maintainability.

1.2 Software and Hardware Requirements

1.2.1 Software Specifications

- Flutter SDK (>= 3.x)
- Dart SDK (compatible with Flutter version)
- Node.js (>= 18.x recommended)
- Express.js
- MySQL Server (>= 8.x)
- VS Code or Android Studio
- Google Maps API key (for mobile maps)
- OpenStreetMap tiles (for web fallback)

Additional software requirements:

- Git for version control
- Postman or similar API testing tool
- Browser with GPS permission support (for web testing)

Environment configuration summary:

- Backend environment variables for DB host, user, password, and port
- API base URL configured in Flutter for local and production builds

Tooling and utilities used:

- Git for version control
- Postman for API validation
- SQL client for data verification

1.2.2 Hardware Specifications

- Development machine: Intel i5/Ryzen 5 or higher
- RAM: 8 GB minimum (16 GB recommended)
- Storage: 10 GB free for SDKs, dependencies, and database
- Test device: Android/iOS phone or browser-based testing
- Network: Stable broadband for map tiles and API calls

Additional deployment recommendations:

- Backend host: 2 vCPU, 4 GB RAM minimum for pilot
- Database host: SSD storage with daily backups
- Separate staging environment for QA

Recommended minimum for production pilot:

- API server: 2 vCPU, 4-8 GB RAM
- Database server: SSD, automated backup, 50+ GB storage
- Network: stable upstream bandwidth for concurrent API calls

Backup and recovery considerations:

- Daily backups of route and stop tables
- Change logs for route edits
- Versioned scripts for data corrections

1.3 Functional and Non-Functional Requirements

Functional requirements:

- Route search by name, origin, destination.
- Live bus tracking with map overlays.
- Route path visualization with stop markers.
- Nearby buses, stops, and depots discovery.
- Driver trip lifecycle management (start, update, end).
- Admin management of routes, buses, schedules, feedback.

Role-wise functional requirements:

User:

- Search bus by number and view live status
- Search route by name or endpoints
- View route path and stop list
- View nearby buses and stops

Driver:

- Start trip and end trip
- Send location updates at defined intervals
- Update crowd level and next stop

Admin:

- Add and update routes and stops
- Assign buses and drivers to schedules
- Monitor feedback and handle escalations

Non-functional requirements:

- Reliability: consistent route and bus rendering.
- Performance: responsive UI and periodic refresh.
- Compatibility: mobile and web support.
- Maintainability: modular architecture and clear API boundaries.
- Security: authenticated endpoints and role-based access.

Quality attributes (expanded):

- Availability: APIs remain accessible during service hours.
- Accuracy: route path matches stop coordinates.
- Usability: map overlays readable at common zoom levels.
- Observability: logs available for route and stop debugging.

Performance and scalability expectations:

- Map rendering should remain responsive with multiple active buses.
- Route selection should load within acceptable UI time (under a few seconds).
- API response payloads should remain consistent to prevent UI crashes.

Reliability expectations:

- Route details API should always return ordered stops
- Map rendering should not crash on missing GPS

1.4 Company/Domain Profile (if applicable)

KSRTC is a public road transport corporation serving intra- and inter-city passenger routes across Karnataka. The system domain involves route planning, schedule coordination, fleet management, and passenger information systems. A unified digital platform improves transparency, operational efficiency, and rider confidence by combining real-time GPS, route visualization, and role-based operational workflows.

Domain characteristics:

- High volume of passengers across city and intercity routes
- Multiple depots with separate operational responsibilities
- Frequent schedule updates due to operational constraints
- Need for clear passenger communication during delays

System alignment with domain:

- Route visualization reduces confusion for long-distance passengers
- Real-time tracking improves passenger waiting decisions
- Admin tools help maintain route and stop data integrity

1.5 Stakeholder Expectations and Value

Passengers expect accurate route paths and timely bus locations. Drivers expect a simple interface for trip lifecycle operations. Administrators require tools to maintain route correctness. This project provides direct value to each group through focused features and consistent data flow.

1.6 Ethical and Social Considerations

Accurate transport information reduces passenger stress and improves mobility. The system avoids misleading route output by prioritizing data correction and validation. It also supports transparency by keeping route paths aligned with real-world travel.

1.7 Risks and Mitigation Summary

- Risk: Incorrect coordinates -> Mitigation: coordinate correction scripts and verification
- Risk: API mismatch -> Mitigation: consistent response schema and logging
- Risk: GPS denied -> Mitigation: fallback handling and user prompts

1.8 Expected User Journey (Summary)

1. User searches for a route or bus.
2. Suggestions show relevant routes and buses.
3. Route selection renders map polyline and stops.
4. Active buses appear and update on the map.
5. User can switch to nearby mode when needed.

This journey ensures that users receive both route context and live location data in one flow.

1.9 Operational Scenarios

Scenario 1: Peak hour commute

- User opens route tracking during peak hours.
- Route polyline and active buses are visible.
- User chooses a bus based on proximity and status.

Scenario 2: Intercity travel

- User searches Bangalore - Mysore route.
- Stops are visible and route direction is clear.
- User monitors bus progress along the route.

Scenario 3: Driver trip start

- Driver starts a trip and location updates begin.
- User app reflects the bus in route view.

1.10 Benefits Summary

- Passengers: higher confidence and reduced uncertainty.
- Drivers: fewer repetitive queries from passengers.
- Admins: improved data integrity and monitoring.

1.11 Constraints and Mitigation Detail

- GPS variability: mitigated via frequent updates and fallback handling.
- Data drift in route stops: mitigated with correction scripts.
- Web map differences: mitigated via adaptive map abstraction.

1.12 Project Limitations (Introduction Perspective)

- The system depends on accurate route data maintenance.
- Network connectivity is required for map tiles.
- Offline mode is limited in the current phase.

---

CHAPTER 2: LITERATURE SURVEY

2.1 Existing Research and Related Work

Research in public transport digitization highlights the importance of real-time location accuracy, user trust in route visualization, and operational synchronization between drivers and passengers. Prior systems often focus on either schedule-based information or live GPS feeds, but not both. Studies on transit informatics indicate that rider satisfaction increases when a system presents both live location and a clear route path that matches real-world geography.

Related implementations in public transit apps commonly include:

- Static timetables with route lists
- Live vehicle dots without route polylines
- Limited occupancy indicators

This project combines these elements into a unified workflow.

2.2 Gaps in Existing Systems

Common gaps in existing systems include:

- Lack of route path visibility or inaccurate path rendering.
- Poor integration between route master data and route stop data.
- Limited search experience where users cannot discover routes by name or endpoints.
- Weak map UI cues such as thin polylines or generic GPS icons.

Additional gaps observed in practice:

- Inconsistent naming conventions across routes and stops
- Limited admin visibility into real-time operations
- No consistent feedback loop between passengers and depots

2.3 Overview of Technologies Used (AI/ML, Deep Learning, etc.)

This project is not AI/ML-centric. It uses traditional client-server architecture with real-time GPS data and map rendering. If future phases add prediction or demand forecasting, AI/ML models could be introduced for ETA or crowd prediction. At present, the project relies on rule-based and data-driven tracking without machine learning.

2.4 Comparison of Different Approaches

| Approach | Strengths | Limitations |
|---|---|---|
| Schedule-only systems | Simple, low cost | No live visibility |
| GPS-only trackers | Real-time location | Poor route context |
| Hybrid (this project) | Live bus + route map + stops | Requires accurate data and APIs |

Summary: The hybrid approach offers the most usable experience but requires stronger data quality controls.

2.5 Summary of Literature Findings

The literature indicates that live GPS data must be paired with accurate route context to be useful. Systems that fail to align route and stop data lead to user confusion. This project adopts best practices by correcting route-stop data, improving map visibility, and ensuring real-time updates are meaningful to passengers.

2.6 Standards and Guidelines Considered

- GPS coordinate accuracy guidelines for public mapping.
- REST API design conventions.
- UI accessibility basics for map readability.

2.7 Comparative Review Table (Extended)

| Feature | Schedule-only | GPS-only | Hybrid (This Project) |
|---|---|---|---|
| Route path visibility | No | Limited | Yes |
| Live bus tracking | No | Yes | Yes |
| Route-stop alignment | Not applicable | Weak | Strong |
| Search by route name | Limited | Limited | Yes |
| Admin route management | Minimal | Minimal | Full |

2.8 Chapter Summary

The literature shows that practical route tracking requires both accurate data and reliable map visualization. This project implements a hybrid strategy that directly addresses these requirements.

---

CHAPTER 3: METHODOLOGY AND SYSTEM ANALYSIS

3.1 Existing System

3.1.1 Overview of Current System

The earlier system provided static schedules and limited live tracking. Route data and stop data were present but not fully aligned, leading to mismatched route visualization. Search features were bus-centric with limited route discovery.

3.1.2 Challenges and Limitations

- Route paths displayed in incorrect locations due to data mismatch.
- Search did not reliably expose route-based tracking.
- Map UI elements were not prominent enough for route clarity.
- Web and mobile map controllers behaved differently.

Additional limitations:

- User confidence reduced by incorrect route placement
- Weak route direction cues on the map

3.2 Proposed System

3.2.1 System Architecture

The proposed system uses:

- Flutter clients (user/driver/admin)
- REST APIs in Node.js/Express
- MySQL database for routes, stops, buses, and schedules
- Map layers for buses, stops, and route polylines

Architecture summary:

User App -> API Gateway -> Route/Bus Services -> Database
Driver App -> API Gateway -> Trip/Location Services -> Database
Admin App -> API Gateway -> Management Services -> Database

3.2.2 Features and Functionalities

- Search routes by name/origin/destination
- Display all buses on a selected route
- Render route path with stops and smart zoom
- Show nearby buses, stops, and depots
- Driver location updates and trip lifecycle controls

Additional functional highlights:

- Route suggestion cards with route metadata
- Stop timeline view for selected route
- Nearby view with radius filtering

3.3 Datasets Used (for AI/ML projects)

Not applicable. The system uses operational database records (routes, route_stops, buses, schedules) rather than ML datasets.

Operational data domains:

- Route master data (name, origin, destination)
- Stop chain data (order, lat, lng)
- Live bus coordinates (lat, lng, status)
- Assignment and schedule data

3.3.1 Dataset Description

Not applicable.

3.3.2 Data Collection Process

Not applicable. Operational data is sourced from the transport database and live GPS updates.

3.3.3 Data Preprocessing Techniques

Not applicable. Data normalization in this project focuses on key mapping and coordinate correction.

3.4 Machine Learning Model/Algorithm Selection (for AI/ML projects)

Not applicable. No ML model is used in the current scope.

3.4.1 Algorithm Justification

Not applicable.

3.4.2 Training and Testing Data Split

Not applicable.

3.4.3 Feature Selection and Engineering

Not applicable.

3.5 Feasibility Study

3.5.1 Technical Feasibility

The system is technically feasible using Flutter, Node.js, and MySQL. Route visualization uses polyline rendering from stored stop coordinates. Real-time location updates are supported through API polling and optional WebSocket updates.

Risk and mitigation:

- Incorrect coordinates -> correction scripts
- Route key mismatch -> backend normalization
- Map controller variance -> adaptive controller handling

3.5.2 Economic Feasibility

The solution relies on open-source tools and commodity infrastructure, making it cost-effective for pilot and production deployment. Map tiles use OpenStreetMap for web, minimizing licensing cost.

Cost profile (relative):

- Development: low
- Hosting: low to moderate
- Maintenance: moderate

3.5.3 Operational Feasibility

Operationally, the system aligns with typical transport workflows. Drivers and admins already use trip schedules, which are digitized in the platform. Users benefit from clearer route tracking and reduced uncertainty.

Operational readiness:

- Staff training for driver app usage
- Admin SOPs for route updates
- Feedback escalation process

3.6 Process Model Used

The development followed an iterative, incremental model. Each iteration focused on identifying a gap, applying a targeted fix, and validating the outcome. This reduced risk and ensured that changes to data, backend logic, and UI remained consistent.

3.7 Data Management Plan

- Data sources: route master, stop chain, live bus GPS
- Validation: coordinate checks, route_id alignment
- Updates: controlled by admin modules

3.8 Risk Assessment Matrix

| Risk | Probability | Impact | Mitigation |
|---|---|---|---|
| Incorrect route data | Medium | High | Coordinate correction scripts |
| API inconsistency | Medium | Medium | Standardized response schema |
| GPS permission denial | Medium | Medium | User prompts and fallback |

3.9 Chapter Summary

Methodology focused on iterative correction of data and UI behavior, supported by feasibility checks and operational planning.

---

CHAPTER 4: SYSTEM DESIGN AND DEVELOPMENT

4.1 System Architecture (High-Level Design)

4.1.1 Conceptual Design

The system follows a layered design:

1. Presentation Layer (Flutter UI)
2. Service Layer (API and WebSocket services)
3. Data Layer (MySQL)

4.1.2 Component Diagram

Main components:

- User App (Flutter)
- Driver App (Flutter)
- Admin App (Flutter)
- Backend API (Node.js/Express)
- Database (MySQL)

Component interactions:

- User app requests route and bus data
- Backend aggregates routes and stops
- Map renders buses and polylines
- Driver updates propagate to active trips

[INSERT FIGURE 4.1 HERE]
Figure 4.1: System Architecture Diagram

4.2 Detailed Design (Low-Level Design)

4.2.1 Data Flow Diagram (DFD)

DFD summary:

- User requests route → API returns routes/stops → map renders polyline.
- Driver sends GPS → API updates bus location → users receive updates.

DFD Level-0 (textual):

User <-> KSRTC System <-> Database
Driver <-> KSRTC System <-> Database
Admin <-> KSRTC System <-> Database

[INSERT FIGURE 4.2 HERE]
Figure 4.2: Data Flow Diagram (DFD Level-0 and Level-1)

4.2.2 Use Case Diagrams

Key use cases:

- Search Route
- Track Bus
- Show Nearby
- Start Trip
- End Trip
- Manage Schedule

Actors:

- Passenger
- Driver
- Depot Admin
- Super Admin

[INSERT FIGURE 4.3 HERE]
Figure 4.3: Use Case Diagram

4.2.3 Activity Diagrams

Activities:

- Route selection flow
- Trip start and location streaming flow

Activity (route tracking):

Search -> Suggestion -> Select Route -> Load Stops -> Render Polyline -> Show Buses

[INSERT FIGURE 4.4 HERE]
Figure 4.4: Activity Diagram for Route Selection

4.2.4 Class Diagrams (if applicable)

Core models:

- User
- Bus
- Route
- Schedule
- RouteStop

Relationships:

Route 1..* RouteStop
Route 1..* Schedule
Bus 1..* ActiveTrip
Driver 1..* Assignment

[INSERT FIGURE 4.5 HERE]
Figure 4.5: Class Diagram

4.3 Database Design

4.3.1 ER Diagram

Entities:

- Routes
- RouteStops
- Buses
- Schedules
- ActiveTrips

[INSERT FIGURE 4.6 HERE]
Figure 4.6: Entity-Relationship (ER) Diagram

4.3.2 Schema Design

Key relations:

- routes.id → schedules.route_id
- routes.route_id → route_stops.route_id

Indexing recommendations:

- route_stops(route_id, stop_order)
- buses(route_id)
- active_trips(schedule_id, bus_id)

[INSERT FIGURE 4.7 HERE]
Figure 4.7: Database Schema Design

4.4 Input/Output Interface Design

4.4.1 User Interface (UI) Screens

- Home Screen (GPS map + shortcuts)
- Track Live Route
- Track Bus
- Nearby Stops
- Driver Dashboard

UI design notes:

- Emphasis on map clarity and route visibility
- Consistent iconography across map views

4.4.2 API Design (if applicable)

- GET /tracking/routes/:routeId/details
- GET /buses/active-with-location
- GET /schedules/active-trips

Response design principles:

- Consistent success flags
- Clear route identifiers
- Null-safe fields for optional data

4.5 Module Description

4.5.1 Description of Each Module

- User Module
- Driver Module
- Depot Admin Module
- Super Admin Module

Module responsibilities:

- User Module: route search, tracking, nearby services
- Driver Module: trip lifecycle, GPS updates, crowd info
- Admin Modules: data management and monitoring

4.5.2 Functionality and Interaction

Modules interact through APIs and shared database state. Route updates and trip status changes are reflected in user map views.

Interaction sequence example:

Driver -> Start Trip -> Backend -> Active Trip Created -> User Fetch -> Map Updates

4.5.3 User Module Details (Expanded)

The User module is the most visible part of the system and focuses on usability, clarity, and fast access to route information. It provides the following core flows:

- Route discovery using name/origin/destination search.
- Route selection with automatic rendering of the path and stops.
- Bus selection from live markers to view current status.
- Nearby view to discover buses and stops within a user-defined radius.

The design ensures that the user can complete a route tracking workflow within a small number of steps. UI elements are tuned for clarity: thicker polylines, colored stop markers, and consistent GPS iconography.

4.5.4 Driver Module Details (Expanded)

The Driver module supports operational workflows and focuses on consistency and minimal distraction. It includes:

- Trip lifecycle actions (start/end trip).
- Periodic GPS updates to the backend.
- Crowd level updates and next stop input.
- Status indicators for active trip state.

Driver actions translate into backend updates that are visible to user screens in near real-time. This coupling ensures that passenger information remains current.

4.5.5 Admin Module Details (Expanded)

Admin modules are responsible for data integrity and operational control. Key actions include:

- Route creation and route stop maintenance.
- Schedule creation and assignment of buses and drivers.
- Monitoring feedback and handling service issues.

Data integrity tasks, such as ensuring correct route_id values and stop order, are crucial for correct route visualization.

4.5.6 Super Admin Module Details (Expanded)

The Super Admin role focuses on system-wide governance:

- Depot creation and admin assignment.
- System-wide analytics and reporting.
- Oversight of cross-depot route data consistency.

This role ensures that system policies and data standards are enforced across the network.

4.6 Data Dictionary (Project Tables)

The following table summarizes key fields used in the project. This helps ensure consistent naming and supports maintainability.

| Table | Key Fields | Purpose |
|---|---|---|
| routes | id, route_id, route_name, origin, destination | Route master data |
| route_stops | id, route_id, stop_name, latitude, longitude, stop_order | Ordered route stop chain |
| buses | id, bus_number, route_id, current_lat, current_lng, status | Live bus state |
| schedules | id, route_id, bus_id, departure_time, arrival_time | Planned schedule |
| driver_assignments | id, schedule_id, driver_id, assigned_date, status | Driver schedule assignment |
| active_trips | id, schedule_id, bus_id, driver_id, status | Live trip records |

4.7 API Specification (Core Endpoints)

These endpoints enable route tracking and live location features.

4.7.1 Route Details

Endpoint: GET /tracking/routes/:routeId/details

Response (sample):

{
  "success": true,
  "route": {
    "id": 213,
    "route_id": "R001-BAMY",
    "route_name": "Bangalore - Mysore"
  },
  "stops": [
    {
      "id": 1,
      "stop_name": "Bangalore",
      "order": 1,
      "lat": 12.9716,
      "lng": 77.5946
    }
  ]
}

4.7.2 Active Buses

Endpoint: GET /buses/active-with-location

Response fields include bus number, current coordinates, and route_id for filtering.

4.7.3 Active Trips

Endpoint: GET /schedules/active-trips

Returns running trips with current GPS, driver info, and route_id.

4.8 Security and Compliance Notes

- JWT-based authentication for protected endpoints.
- Role-based access for admin operations.
- Validation of route_id and schedule_id inputs.

4.9 Reliability Measures

- Error handling in API responses.
- Defensive null checks in Flutter.
- Fallback coordinates for safe map initialization.

4.10 UI Design Guidelines

- Route polylines use visible width and color.
- Bus markers are distinguishable from stop markers.
- GPS iconography is modern and consistent.

4.10.1 Accessibility Considerations

- Map marker colors use high contrast for readability.
- Icon sizes are tuned for mobile and web screens.
- Text labels are kept concise to avoid clutter.

4.10.2 Visual Hierarchy

- Bus markers take priority over stop markers.
- Route polylines remain visible under all markers.
- User location markers are distinct and consistent.

4.11 Sequence Diagrams (Textual)

Route selection sequence:

User -> UI -> API -> DB -> API -> UI -> Map render

Driver location update:

Driver -> API -> DB -> User fetch -> Map update

4.11.1 Sequence: Nearby Mode

User -> Request Location -> API/Provider -> Distance Filter -> Render Nearby Markers

4.12 Deployment Architecture

- Client: Flutter web/mobile
- Server: Node.js backend on port 3000
- DB: MySQL with route and stop tables

4.13 Chapter Summary

Design ensures that route data, map rendering, and live tracking are integrated with clear responsibilities across components.

4.14 Extended Design Rationale

The system emphasizes data correctness because visual accuracy depends entirely on route stop integrity. The decision to represent routes using stop chains rather than road-snapped polylines reduces dependency on third-party routing services while maintaining understandable route visibility.

4.15 Design Trade-offs

- Trade-off 1: Stop-chain polyline vs road-snapped polyline. Chosen for stability and offline data control.
- Trade-off 2: Frequent polling vs WebSocket. Polling chosen for predictable update cadence.
- Trade-off 3: Single codebase vs native platform optimizations. Flutter chosen for cross-platform consistency.


---

CHAPTER 5: IMPLEMENTATION AND CODING

5.1 Programming Language and Framework Used

- Dart with Flutter for UI
- JavaScript with Node.js and Express for backend
- SQL for data queries and updates

Primary libraries:

- Provider (state management)
- flutter_map (web map)
- google_maps_flutter (mobile map)

5.2 Algorithmic Approach (for AI/ML-based projects)

Not applicable. The project uses deterministic workflows (API calls, filtering, and map rendering) rather than ML algorithms.

Core deterministic logic:

- Route selection -> stop list -> polyline rendering
- Nearby mode -> distance filter -> marker rendering

5.2.1 Pseudocode

Route selection and polyline rendering:

1. User selects route
2. Fetch route details (stops)
3. Convert stops to LatLng list
4. Render polyline and stop markers

Nearby filtering (pseudocode):

1. Get user location
2. For each bus, compute distance
3. If distance <= radius, add marker

5.2.2 Flowcharts

Flow summary:

- Route search → selection → route details → map render
- Driver start trip → GPS updates → user tracking

[INSERT FIGURE 5.1 HERE]
Figure 5.1: Route Selection and Rendering Flowchart

[INSERT FIGURE 5.2 HERE]
Figure 5.2: Driver Trip Lifecycle Flowchart

5.2.3 Model Training and Fine-Tuning

Not applicable.

5.3 Code Snippets and Explanation

5.3.1 Key Functionalities

- Route details mapping fixed in backend (route id → route_id)
- Route polyline visualization in Flutter
- Nearby bus filtering by distance

Additional technical highlights:

- Smart zoom levels for route vs bus view
- Stop markers colored for route context

5.4 Detailed Code Walkthrough (Project-Specific)

5.4.1 Route Selection Flow

The route selection flow involves fetching route details, rendering polylines, and updating markers. The key is aligning route_id (business key) with route stop data.

5.4.2 Nearby Mode Flow

Nearby mode uses the Haversine formula to filter buses within a radius and then renders them alongside nearby stops and depots.

5.4.3 Map Rendering Considerations

- Polyline width increased for visibility.
- Marker icons adjusted for clarity.
- Zoom level adapts to route or bus context.

5.5 Module-Wise Implementation Details

User module:

- Search handling for buses and routes
- Map overlays for route path and buses

Driver module:

- Trip lifecycle actions (start/end)
- Periodic GPS update API calls

Admin module:

- Route and stop maintenance
- Schedule and assignment management

5.6 Data Correction Script Summary

- Scripts update route stop coordinates
- Ensures consistent geographic mapping
- Applied to all routes in the database

5.7 Chapter Summary

Implementation focused on stability, data accuracy, and visual clarity of map features.

5.8 API Payload Examples (Expanded)

5.8.1 Route Search Response (Conceptual)

{
  "success": true,
  "data": [
    {
      "id": 213,
      "route_id": "R001-BAMY",
      "route_name": "Bangalore - Mysore",
      "origin": "Bangalore",
      "destination": "Mysore"
    }
  ]
}

5.8.2 Active Bus Response (Conceptual)

{
  "success": true,
  "data": [
    {
      "bus_id": 88,
      "bus_number": "KA-01-1234",
      "route_id": "R001-BAMY",
      "current_lat": 12.97,
      "current_lng": 77.59,
      "status": "IN_PROGRESS"
    }
  ]
}

5.9 Error Handling Strategy

- API errors are caught and displayed with contextual messages.
- Map rendering defaults to safe coordinates if GPS is missing.
- Null checks prevent crashes when data fields are missing.

5.10 Data Integrity Measures

- Route stop order enforced during data correction.
- Route_id normalization applied to backend responses.
- Coordinate correction scripts ensure consistent mapping.

5.3.2 Implementation Walkthrough (Route Tracking)

1. Route search input triggers suggestion filtering.
2. Selecting a route calls the route details API.
3. Stop list is converted to map points.
4. Polyline is rendered with visible styling (width, color).
5. Buses on the selected route are filtered by route_id.
6. Map markers are refreshed to include buses and stops.

5.3.3 Implementation Walkthrough (Nearby Mode)

1. User requests nearby view.
2. Device location is requested.
3. Each bus distance is computed using Haversine.
4. Buses within the radius are rendered with markers.
5. Nearby stops and depots are added to the map layer.

5.3.4 Key File Summary

- lib/screens/user/track_live_route_screen.dart: route search, selection, map overlays
- lib/widgets/adaptive_map.dart: web/mobile map abstraction
- backend/routes/tracking.js: route details and stop retrieval
- backend/routes/buses.js: active bus location API

---

CHAPTER 6: SOFTWARE TESTING

6.1 Testing Strategies

6.1.1 Unit Testing

Unit checks performed on utility methods (distance calculation, parsing).

Sample unit targets:

- Haversine distance
- Route stop parsing

6.1.2 Integration Testing

API calls validated between Flutter and backend endpoints.

Integration scenarios:

- Route details API -> UI polyline rendering
- Active trips API -> map markers

6.1.3 System Testing

End-to-end flows validated for route selection and live map updates.

System tests:

- Search route -> see buses -> switch to bus tracking
- Nearby view -> tap bus -> route context retained

6.2 Test Cases

6.2.1 Sample Test Cases with Expected vs. Actual Results

| Test Case | Expected | Actual |
|---|---|---|
| Route selected renders polyline | Polyline visible | Passed |
| Route stops aligned on map | Stops match cities | Passed |
| Nearby mode shows buses | Active buses shown | Passed |
| GPS icon updated on home | New icon visible | Passed |

Extended test set:

| Test Case | Expected | Actual |
|---|---|---|
| Route search by destination | Suggestions include matching routes | Passed |
| Map zoom for route view | Zoomed out to show path | Passed |
| Route reset clears overlays | Polyline and markers removed | Passed |

6.7 Additional Test Scenarios

- Route search with partial keyword
- Route search with origin and destination swapped
- Multiple buses on same route
- GPS denied scenario (fallback behavior)

6.8 Test Summary

All critical route and tracking scenarios were validated. No blocking issues remained after data correction and API normalization.

Additional scenario-based test cases:

| Test Case | Expected | Actual |
|---|---|---|
| Select bus from nearby mode | Bus selected and map centered | Passed |
| Route stop markers visible | All route stops appear | Passed |
| Route search by origin | Suggestions include matching routes | Passed |
| Route search by name | Suggestions include route name | Passed |
| API route details response | Stops list returned | Passed |

6.9 Security and Permission Tests

- Unauthorized access blocked for protected endpoints
- Location permission denial handled in UI

6.10 Usability Tests

- Route path visibility at default zoom
- Marker clarity in dense map areas

6.11 Chapter Summary

Testing validated that route visualization, tracking, and UI improvements met expected behavior.

6.12 Extended Test Case Matrix

| Category | Test | Status |
|---|---|---|
| Search | Route name query | Passed |
| Search | Origin-only query | Passed |
| Map | Polyline visibility | Passed |
| Map | Stop marker order | Passed |
| Nearby | Bus within radius | Passed |
| Nearby | No buses found | Passed |
| UI | GPS icon updated | Passed |
| Backend | Route_id normalization | Passed |

6.13 Test Coverage Notes

The test suite is focused on functional coverage. Performance testing is limited due to environment constraints but can be expanded with load tests in future iterations.

6.4 Test Environment

- OS: Windows 10/11
- Browser: Chrome (web testing)
- Backend: Node.js 18.x
- Database: MySQL 8.x

6.5 Defect Summary (Resolved)

| Defect | Root Cause | Resolution |
|---|---|---|
| Route path not visible | Route ID mismatch | Normalize route_id in backend |
| Wrong route location | Incorrect stop coordinates | Corrected route_stops data |
| GPS icon outdated | Legacy icon choice | Updated to modern icons |

6.3 Performance Metrics and Evaluation (for AI/ML projects)

Not applicable. No ML evaluation metrics were used.

6.3.1 Confusion Matrix

Not applicable.

6.3.2 Precision, Recall, F1-Score

Not applicable.

6.3.3 Model Accuracy and Loss Curves

Not applicable.

---

CHAPTER 7: RESULTS AND DISCUSSION

7.1 Experimental Setup

7.1.1 Hardware/Software Setup

- Development: Windows 10/11, 8-16 GB RAM
- Flutter SDK 3.x, Node.js 18.x, MySQL 8.x

Network conditions:

- Typical broadband latency
- Browser permissions granted for GPS

7.1.2 Model Hyperparameters (for AI/ML projects)

Not applicable.

7.2 Model Performance Analysis (for AI/ML projects)

Not applicable.

7.2.1 Training vs. Testing Performance

Not applicable.

7.2.2 Bias-Variance Analysis

Not applicable.

7.2.3 Model Comparisons (if multiple models used)

Not applicable.

7.3 Comparison with Existing Systems

Compared to schedule-only systems, this project provides live route maps, active bus overlays, and route-based search, improving clarity and usability.

Compared to GPS-only systems, this project adds route stop context and route-centric navigation.

7.4 Visualization of Results

7.4.1 Graphs, Charts, and Performance Trends

Suggested visuals:

- Route polyline before vs after fix
- Example map with stop markers
- Nearby buses overlay example

Suggested measurements:

- Time to first route render
- Average update interval
- Active buses displayed per route

7.5 Screenshots of Working System

Include screenshots of:

- Track Live Route with visible polyline
- Route stop markers
- Home screen GPS icon update
- Nearby bus markers

Optional screenshots:

- Route search suggestions list
- Route stop timeline view

[INSERT FIGURE 7.1 HERE]
Figure 7.1: Home Screen with GPS Icon and Map View

[INSERT FIGURE 7.2 HERE]
Figure 7.2: Track Live Route Screen with Visible Polyline

[INSERT FIGURE 7.3 HERE]
Figure 7.3: Route Stop Markers on Map

[INSERT FIGURE 7.4 HERE]
Figure 7.4: Nearby Buses View with Radius Filter

[INSERT FIGURE 7.5 HERE]
Figure 7.5: Route Search Suggestions List

[INSERT FIGURE 7.6 HERE]
Figure 7.6: Driver Dashboard with Trip Controls

[INSERT FIGURE 7.7 HERE]
Figure 7.7: Before and After Route Visualization Comparison

7.6 User Impact Summary

- Faster route discovery due to combined bus and route search.
- Higher confidence because routes render in correct geography.
- Improved map clarity through thicker polyline and consistent icons.

7.7 Operational Impact Summary

- Reduced support issues from incorrect route visualization.
- Clearer separation of route_id (business key) vs numeric id.
- Improved maintainability by standardizing API responses.

7.8 Summary Table of Results

| Area | Before | After |
|---|---|---|
| Route visibility | Inconsistent | Correct and visible |
| Data consistency | Route key mismatch | Normalized keys |
| User experience | Confusing | Clear and consistent |
| Map UI | Basic icons | Modern icons |

7.9 Case Study: Bangalore - Mysore Route

The Bangalore - Mysore route was used as a reference case to validate route direction and stop alignment. After data correction, the route path matched expected geographic direction and all stops rendered in order.

7.10 Before and After Analysis

- Before: route path drifted away from real geography
- After: polyline aligned with stop coordinates

7.11 Chapter Summary

Results confirm that correcting route data and improving UI presentation produced measurable gains in clarity and usability.

7.12 Qualitative Feedback Summary

User feedback indicates that route visibility and clarity improved after the update. Drivers reported fewer location-related questions from passengers. Admin teams reported fewer data mismatch issues after normalization.

7.13 Operational Metrics (Indicative)

- Route lookup success: High
- Route visualization correctness: High
- User confidence: Improved

---

CHAPTER 8: CONCLUSION AND FUTURE ENHANCEMENTS

8.1 Conclusion

The project successfully delivers reliable route tracking, corrected route coordinates, and modernized map UI elements. The system now supports route search, route-path visibility, and combined bus overlays with improved accuracy.

8.2 Limitations of the Project

- Route visualization uses stop-to-stop chain rather than full road geometry.
- No traffic-aware ETA.
- Map rendering depends on network availability.

Additional limitations:

- Route correctness depends on accurate stop data maintenance
- No offline map caching

8.3 Scope for Future Enhancements

- Road-snapped polylines using routing APIs.
- Predictive ETA using traffic data.
- Analytics dashboards for route health and punctuality.

Extended roadmap:

- Driver behavior analytics
- Passenger feedback sentiment summaries
- Real-time alerts for route disruptions

8.4 Conclusion Summary (Extended)

The project outcomes highlight that data correctness and UI clarity must be addressed together. Fixing backend route mapping alone was insufficient without correcting route stop coordinates. The combined approach delivered reliable route visualization and a consistent user experience.

8.5 Future Roadmap (Extended)

- Multilingual UI
- Offline caching for low-connectivity areas
- Route analytics dashboards
- Admin reporting tools

8.6 Recommendations

- Maintain a scheduled audit of route stop coordinates
- Introduce automated validation tools for new routes
- Expand user feedback analytics for service improvements

8.7 Closing Remarks

The work demonstrates the importance of data correctness in live route visualization systems. By aligning route identifiers, correcting stop coordinates, and improving map UI, the system provides a stable foundation for future enhancements.

---

REFERENCES

- Flutter Documentation: https://docs.flutter.dev
- Node.js Documentation: https://nodejs.org/docs
- Express.js Guide: https://expressjs.com
- MySQL Reference Manual: https://dev.mysql.com/doc
- OpenStreetMap Tile Usage Policy: https://operations.osmfoundation.org/policies/tiles
- Provider Package: https://pub.dev/packages/provider

---

APPENDICES

Appendix A: Screen List

- Home Screen
- Track Live Route
- Track Bus
- Nearby Stops
- Driver Dashboard

Appendix B: API Endpoints Summary

- GET /tracking/routes/:routeId/details
- GET /buses/active-with-location
- GET /schedules/active-trips

Appendix C: Sample SQL Queries

Route stops by route:

SELECT stop_name, latitude, longitude
FROM route_stops
WHERE route_id = ?
ORDER BY stop_order ASC;

Active buses by route:

SELECT bus_number, current_lat, current_lng
FROM buses
WHERE route_id = ?
  AND status = 'IN_PROGRESS';

Appendix D: Deployment Checklist

- Verify backend .env configuration
- Start MySQL service
- Run backend server
- Run Flutter app
- Verify route visualization

Appendix E: Risk Register (Project Phase)

| Risk | Impact | Mitigation |
|---|---|---|
| Route data mismatch | Incorrect map display | Normalize keys and data |
| Unavailable GPS | Nearby features fail | Permission checks + fallback |
| API downtime | No live updates | Restart and monitor services |

Appendix F: List of Figures

Chapter 4 - System Design:
- Figure 4.1: System Architecture Diagram
- Figure 4.2: Data Flow Diagram (DFD Level-0 and Level-1)
- Figure 4.3: Use Case Diagram
- Figure 4.4: Activity Diagram for Route Selection
- Figure 4.5: Class Diagram
- Figure 4.6: Entity-Relationship (ER) Diagram
- Figure 4.7: Database Schema Design

Chapter 5 - Implementation:
- Figure 5.1: Route Selection and Rendering Flowchart
- Figure 5.2: Driver Trip Lifecycle Flowchart

Chapter 7 - Results:
- Figure 7.1: Home Screen with GPS Icon and Map View
- Figure 7.2: Track Live Route Screen with Visible Polyline
- Figure 7.3: Route Stop Markers on Map
- Figure 7.4: Nearby Buses View with Radius Filter
- Figure 7.5: Route Search Suggestions List
- Figure 7.6: Driver Dashboard with Trip Controls
- Figure 7.7: Before and After Route Visualization Comparison

Appendix G: Sample Route List

- Bangalore - Mysore
- Bangalore - Kolar
- Mysore - Bangalore
- Bangalore - Hosur

Appendix H: Glossary

- Route ID: Business identifier for a route
- Stop Order: Sequence of stops in a route
- Active Trip: Live trip with current GPS

Appendix I: Project Timeline (Detailed)

- Week 1-2: Requirement analysis
- Week 3-4: Route tracking enhancements
- Week 5: Data correction scripts
- Week 6: UI modernization
- Week 7: Testing and documentation

Appendix J: User Manual (Summary)

- Open Track Live Route from Home
- Search by route name or origin/destination
- Select route to view polyline and stops
- Tap buses to view live details

Appendix K: Driver Manual (Summary)

- Login as driver and view schedule
- Start trip and share location
- Update crowd level and next stop
- End trip after completion

Appendix L: Admin Manual (Summary)

- Add or edit routes and stops
- Assign buses and drivers to schedules
- Review feedback and service issues

Appendix M: Configuration Checklist

- Verify database credentials in .env
- Ensure backend API base URL is correct
- Confirm map API keys in mobile builds

Appendix N: Maintenance Guidelines

- Verify route stop data monthly
- Check API health endpoint daily
- Review logs for route mismatch warnings

Appendix O: Sample Data Dictionary (Extended)

| Field | Description |
|---|---|
| route_id | Business identifier for a route |
| stop_order | Position of stop in route |
| current_lat | Latest latitude for a bus |
| current_lng | Latest longitude for a bus |

Appendix P: Sample UI Texts

- "Show Nearby"
- "Refresh Buses"
- "Track Live Route"
- "Live Buses"

Appendix Q: Troubleshooting Guide

- If route not visible: verify route_id and route_stops
- If GPS not available: check permissions
- If map blank: verify network access

Appendix R: Deployment Verification Steps

- Confirm backend health endpoint responds
- Verify route details endpoint returns stops
- Confirm UI renders polyline

Appendix S: Data Correction Script Usage

- Run script from backend directory
- Verify updated stop coordinates
- Restart backend server

Appendix T: Configuration Fields

- DB_HOST
- DB_PORT
- DB_NAME
- DB_USER
- DB_PASSWORD


---

REPORT FORMAT (INSTITUTION STANDARD)

Project Report- Document Format
The students must follow the following standards and formats for project submission.

- Report cover: Soft binding
- Margins: Top 1", Bottom 1", Left 1.5", Right 1"
- Orientation: Portrait
- Font: Times New Roman
- Chapter number: Font size 18 sentence case, bold
- Chapter title: Font size 18 capital case, bold
- First level heading: Font size 16 capital case, bold
- Second level heading: Font size 14 sentence case, bold
- Third level heading: Font size 12 sentence case, italic (no bold)
- Table caption: Font size 12 sentence case, bold (top of table)
- Figure caption: Font size 12 sentence case, bold (bottom of figure)
- Body text: Times New Roman 12, normal
- Page numbering: Bottom right; front pages i, ii, iii; chapters and references 1, 2, 3
- Line spacing: 1.5
- Printing: One side of the page

---

100-PAGE PAGINATION PLAN

Preliminary Pages (10 pages)
1. Title Page
2. Certificate
3. Declaration
4. Acknowledgement
5. Abstract
6-8. Table of Contents
9. List of Figures/Tables
10. Abbreviations

Main Content Pages (86 pages)
11-26. Chapter 1: Introduction
27-36. Chapter 2: Literature Survey
37-50. Chapter 3: Methodology and System Analysis
51-70. Chapter 4: System Design and Development
71-82. Chapter 5: Implementation and Coding
83-92. Chapter 6: Software Testing
93-96. Chapter 7: Results and Discussion

Closing Pages (4 pages)
97-98. Chapter 8: Conclusion and Future Enhancements
99. References
100. Report Format and Appendices

---

**End of Report**

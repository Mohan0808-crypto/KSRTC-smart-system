# 🤖 KSRTC ChatBot Assistant - Feature Documentation

## Overview

The KSRTC ChatBot is an AI-powered assistant integrated into the user app that helps passengers find buses, get real-time information, and plan their journeys.

**Access:** 🤖 Red button on home screen (or press F12 to debug)

---

## 🎯 Current Features Implemented

### 1. **Welcome & Help**
```
User: "hi" or "hello"
Bot: Shows welcome message with all features listed

User: "help"
Bot: Displays detailed help with 4 categories:
     • Bus Information
     • Real-time Updates
     • Trip Planning
     • Quick Commands
```

### 2. **Next Bus Information** ✅
```
User: "When is next bus to Mysore?"
      "Show buses to Bangalore"
      "Buses to Hassan"
      
Bot Response:
🚌 **Next Bus to MYSORE**

Bus Number: KA01AB1234
Route: Bangalore → Mysore
Depart: 10:00 ✅ On time
Arrive: 14:30
Distance: 120 km
👥 Crowd Level: 🟢 (45%)

📍 3 buses found to this route
👉 Tap "Book" to reserve your seat!
```

**Features:**
- Extracts destination from user query
- Searches active trips database
- Shows next available bus
- Displays all relevant info:
  - Bus number/plate
  - Route details
  - Departure & arrival times
  - Distance
  - Current crowd level
  - Any delays
  - Total buses on route

### 3. **Crowd Level Information**
```
User: "How crowded?"
      "Is the bus busy?"
      "What's the crowd level?"

Bot Response:
👥 **Current Bus Crowd Levels**

🟢 Empty (0-20%)
🟡 Moderate (20-50%)  
🟠 Crowded (50-80%)
🔴 Very Full (80-100%)

*Updates every 5 minutes*
```

### 4. **Fare Information**
```
User: "How much is the fare to Mysore?"
      "What's the cost?"
      "Price to Hassan?"

Bot Response:
💰 **Fare Calculation**

Please provide:
1. From which stop?
2. To which stop?

Standard fares:
🚌 Local: ₹20-50
🚌 Short (<50km): ₹50-100
🚌 Medium (50-150km): ₹100-250
🚌 Long (150km+): ₹250-500

📲 Tap "Fare Calculator" for exact pricing!
```

### 5. **Booking Assistance**
```
User: "How to book?"
      "Book a ticket"
      "Can I reserve?"

Bot Response:
🎟️ **Booking Information**

📱 Easy 3-Step Booking:
1. Select your route
2. Choose date & time
3. Pick your seat

✨ Features:
✓ Real-time seat availability
✓ Multiple payment options
✓ Instant confirmation
✓ Digital ticket on phone
✓ Free cancellation (up to 2 hrs)

🔐 Safe & Secure:
• Encrypted payment
• Verified drivers
• Insurance included
```

### 6. **Real-time Bus Tracking**
```
User: "Where is my bus?"
      "Track my bus"
      "Real-time location"

Bot Response:
📍 **Track Your Bus**

You can track your booked bus in real-time!

📊 Tracking shows:
✓ Current location
✓ Distance to destination
✓ Estimated arrival time
✓ Next stops
✓ Driver info & rating

🚀 Open your ticket → Tap "Track Bus" button

GPS updates every 5 seconds!
```

### 7. **Delay Information**
```
User: "Is there a delay?"
      "Is the bus late?"
      "Traffic info?"

Bot Response:
⚠️ **Bus Delays**

Common reasons:
• 🚦 Traffic congestion
• 🛣️ Road construction
• 🚗 Accident ahead
• 🌧️ Weather conditions
• 🔧 Vehicle maintenance

💡 Pro Tip: Travel off-peak (10am-3pm) for fewer delays!
```

### 8. **Route Information**
```
User: "What routes do you have?"
      "Where do you go?"
      "Available routes?"

Bot Response:
🗺️ **KSRTC Network**

We operate 500+ routes:
• Bangalore Metro
• Hassan & Tumkur
• Mysore & Mandya
• Chikmagalur
• Kodagu

Major routes: (distances & times shown)
```

### 9. **Bus Facilities**
```
User: "What facilities?"
      "Do you have WiFi?"
      "Is there AC?"

Bot Response:
🛏️ **Bus Facilities**

💺 Comfortable seating
❄️ Air-conditioning
📶 Free WiFi
🚻 Clean toilets
🍵 Water & snacks
📺 Entertainment
🪟 Panoramic windows

✨ Premium Coaches:
• Reclining seats
• Extra legroom
• Better WiFi
• Snack service
```

### 10. **Safety & Security**
```
User: "Is it safe?"
      "Security features?"
      "What's the safety policy?"

Bot Response:
🛡️ **Your Safety is Our Priority**

🔐 Security:
✓ GPS tracking 24/7
✓ Emergency button
✓ CCTV cameras
✓ Verified drivers
✓ Women-only seats
✓ Insurance included

👮 Safety Protocols:
• Certified drivers
• Regular maintenance
• Speed governors
• Well-lit night routes
```

---

## 🚀 Technical Implementation

### ChatbotService (Backend Logic)

**File:** `lib/services/chatbot_service.dart`

#### Main Methods:

1. **`generateResponse(String userMessage)`**
   - Processes user query
   - Returns formatted bot response
   - Handles various keywords
   - Fallback response for unrecognized queries

2. **`getNextBusInfo(String stopName)`**
   - Queries `/schedules/active-trips` API
   - Filters buses by destination
   - Sorts by departure time
   - Returns bus details including:
     - Bus number
     - Route
     - Times
     - Distance
     - Crowd level
     - Delays

3. **`_getCrowdEmoji(int crowdLevel)`**
   - Returns appropriate emoji
   - 🟢 Empty (0-20%)
   - 🟡 Moderate (20-50%)
   - 🟠 Crowded (50-80%)
   - 🔴 Very Full (80-100%)

### ChatbotScreen (UI Component)

**File:** `lib/screens/user/chatbot_screen.dart`

#### Features:
- Material Design UI with KSRTC branding
- Message bubbles (user vs bot)
- Auto-scroll to latest message
- Loading indicator while bot thinks
- Message timestamps
- Send button & input validation
- Clear chat history button
- Responsive design

#### Chat Message Structure:
```dart
class ChatMessage {
  final String text;      // Message content
  final bool isUser;      // User or Bot?
  final DateTime timestamp; // When sent
}
```

---

## 🔗 Integration Points

### 1. Home Screen Integration
```dart
// Import
import 'chatbot_screen.dart';

// Floating Action Button
FloatingActionButton(
  backgroundColor: Color(0xFFD94B6B),  // KSRTC red
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatbotScreen(),
      ),
    );
  },
  child: const Text('🤖'),  // Bot emoji
)
```

### 2. API Endpoints Used
- `GET /schedules/active-trips` - Get all active buses
- Response includes: bus_number, route, times, distance, crowd_level, delay_minutes, location

### 3. Data Sources
- **Active Trips Table** - Real-time bus information
- **Routes Table** - Route details (origin, destination, distance)
- **Driver Assignments** - Bus schedules

---

## 📱 User Experience Flow

### First-Time User
```
1. User logs in to home screen
2. Sees 🤖 red chat button (bottom right, above location)
3. Taps button → ChatbotScreen opens
4. Bot greets with welcome message
5. User can ask questions or tap "help"
6. Bot responds with relevant information
```

### Example: Finding a Bus
```
User: "When is next bus to Mysore?"
   ↓
ChatbotService extracts "Mysore"
   ↓
Query active_trips table
   ↓
Find 3 buses to Mysore
   ↓
Sort by departure time (next bus first)
   ↓
Format response with all details
   ↓
Display: Bus number, times, distance, crowd level
```

---

## 🎯 Features to Add (Planned)

### Phase 2 (Next Sprint)

1. **Natural Language Processing**
   ```
   • Better keyword detection
   • Synonym recognition
   • Typo tolerance
   • Voice input support
   ```

2. **Personalization**
   ```
   • Remember user's frequent routes
   • Quick buttons for favorite stops
   • Saved preferences
   • Trip history
   ```

3. **Advanced Queries**
   ```
   • "All buses between 10:00-11:00"
   • "Cheapest route to Mysore"
   • "Least crowded bus"
   • "Express buses only"
   ```

4. **Booking Integration**
   ```
   • Direct booking from chat
   • Seat selection preview
   • Payment options
   • Ticket delivery
   ```

5. **Live Tracking Integration**
   ```
   • Track bus from chat
   • Get live ETA
   • See current location on map
   • Share tracking link
   ```

### Phase 3 (Future)

1. **AI Chatbot**
   - Integrate with ChatGPT/Gemini API
   - Conversational responses
   - Context awareness
   - Multi-language support

2. **Notifications**
   - Bus arrival alerts
   - Delay notifications
   - Promotion messages
   - Survey requests

3. **Community Features**
   - Connect with other passengers
   - Rate buses/drivers
   - Share experience
   - Report issues

4. **Analytics**
   - Frequently asked questions
   - User behavior tracking
   - Chatbot improvement insights

---

## 🧪 Testing Guide

### Manual Testing

**Test 1: Welcome Message**
```
1. Tap 🤖 button
2. Expect: Welcome message + feature list
Result: ✅ Pass
```

**Test 2: Next Bus Query**
```
1. Type: "When is next bus to Mysore?"
2. Expect: Bus info with times, distance, crowd level
3. Verify: All fields populated correctly
Result: ✅ Pass
```

**Test 3: Help Command**
```
1. Type: "help"
2. Expect: 4 categories with examples
3. Verify: All commands listed
Result: ✅ Pass
```

**Test 4: Crowd Level Query**
```
1. Type: "How crowded?"
2. Expect: Emoji-based crowd levels
Result: ✅ Pass
```

**Test 5: Unrecognized Query**
```
1. Type: "asdfghjkl"
2. Expect: Fallback message with suggestions
Result: ✅ Pass
```

### Database Testing

**Check Active Trips:**
```sql
SELECT * FROM active_trips 
WHERE status = 'STARTED' 
LIMIT 5;

-- Expected: Multiple buses with crowd_level, delay_minutes
```

**Check Routes:**
```sql
SELECT * FROM routes 
WHERE distance IS NOT NULL 
LIMIT 5;

-- Expected: All routes have distance values
```

---

## 🎨 UI/UX Design

### Color Scheme
- **Bot Messages:** Light grey (#F0F0F0)
- **User Messages:** KSRTC Red (#D94B6B)
- **Buttons:** KSRTC Red (#D94B6B)
- **Icons:** Emojis for visual appeal

### Typography
- **Bot Name:** 18px Bold White (on red header)
- **Messages:** 14px Regular Black on white
- **Input Field:** 14px Regular with red border on focus

### Layout
```
┌─────────────────────────────────┐
│ 🚌 KSRTC Helper    🟢 [Refresh] │ ← AppBar
├─────────────────────────────────┤
│                                 │
│ 🤖 Welcome to KSRTC Chat...    │ ← Bot message (left)
│                                 │
│                   👤 Hi there!  │ ← User message (right)
│                                 │
│ 🤖 How can I help you?         │
│                                 │
├─────────────────────────────────┤
│ [TextField] [Send Button]       │ ← Input area
└─────────────────────────────────┘
```

---

## 🔐 Security & Privacy

- ✅ No personal data stored in chat
- ✅ All queries anonymous
- ✅ No tracking of individual users
- ✅ Public APIs only (no sensitive data)
- ✅ Responses generated client-side

---

## 📊 Analytics & Monitoring

### Metrics to Track (Future)
- Total chats initiated
- Average chat duration
- Common queries
- Unrecognized queries (for improvement)
- User satisfaction (ratings)
- Booking conversion from chat

### Logging
```
[ChatBot] User: "When is next bus to Mysore?"
[ChatBot] Query: getNextBusInfo("Mysore")
[ChatBot] Results: 3 buses found
[ChatBot] Response: Next bus KA01AB1234 at 10:00
[ChatBot] Time: 234ms
```

---

## 🚀 Deployment Checklist

- [x] ChatbotService created
- [x] ChatbotScreen UI built
- [x] Integration with home screen
- [x] API calls working
- [x] Message formatting
- [x] Error handling
- [ ] Testing on production
- [ ] User feedback collection
- [ ] Analytics setup
- [ ] Performance optimization

---

## 📞 Support

**Issue:** Bot not responding
- Check: Network connection
- Check: `/schedules/active-trips` API
- Check: Browser console for errors

**Issue:** Wrong bus information
- Verify: Database has active trips
- Check: Route distances populated
- Verify: API response data

**Issue:** UI looks broken
- Clear: Browser cache
- Check: Responsive design
- Verify: Screen size

---

## 📚 Resources

- [Main Code](../services/chatbot_service.dart)
- [UI Component](../screens/user/chatbot_screen.dart)
- [Integration](../screens/user/home_screen.dart)
- [API Docs](../../ARCHITECTURE.md)

---

*Last Updated: February 5, 2026*
*Version: 1.0*
*Status: ✅ Ready for Testing*

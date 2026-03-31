# ChatBot Testing Guide

## 🚀 Quick Start

### **Live URL**
👉 https://ksrtc-7d553.web.app

### **How to Access ChatBot**
1. Open the web app
2. Login with any user account
3. Look for 💬 button on home screen (bottom-left area)
4. Tap to open ChatBot
5. Type your question!

---

## 🧪 Test Scenarios

### **Test 1: Next Bus Query**
```
User Input: "When is the next bus to Mysore?"

Expected Response:
🚌 Found N buses available:

1. 🚌 Bus KA-01-AB-2024 (AC Sleeper)
   Route: Bangalore to Mysore
   Departure: 14:30 | Fare: ₹150
   [more buses...]
```

### **Test 2: Fare Inquiry**
```
User Input: "How much is the fare to Bangalore?"

Expected Response:
💰 Here's the fare information:

📍 Route Name
   Bangalore → Destination
   Distance: XX km | Fare: ₹XXX
   [more routes...]
```

### **Test 3: Bus Tracking**
```
User Input: "Track bus KA-01-AB-2024"

Expected Response:
🚌 Bus KA-01-AB-2024 Tracking Info:
   Driver: [Driver Name]
   Route: [From] → [To]
   Location: [Current Location]
   Speed: XX km/h
   Last Updated: X minutes ago
```

### **Test 4: Complaint Registration**
```
User Input: "The bus was very dirty"

Expected Response:
Your complaint has been registered successfully!
   Ticket ID: CMPL-[timestamp]-[id]
   Issue Type: CLEANLINESS
   Status: Open

Our team will review your complaint shortly.
```

### **Test 5: Help Command**
```
User Input: "Help"

Expected Response:
📚 Here's what I can help with:

1️⃣ **Bus Information**
   "When is next bus to Mysore?"
   
2️⃣ **Fares**
   "How much to Hassan?"
   
[... more options ...]
```

### **Test 6: Greeting**
```
User Input: "Hi" or "Hello"

Expected Response:
👋 Hello! I'm KSRTC Helper Bot.

I can help you with:
• 🚌 Next bus to any location
• 💵 Fare information
• 📍 Bus tracking
• 🎫 Ticket booking
• 📝 Complaints
• 🗺️ Route information

Try asking: "When is the next bus to Mysore?"
```

---

## 🔍 Common Query Variations

### **Next Bus Queries** (Should all work)
- "When is the next bus to Mysore?"
- "What buses go to Bangalore?"
- "Show me buses to Hassan"
- "Any buses to Tumkur in next 30 minutes?"
- "Bus to Mysore please"
- "When is next bus?"

### **Fare Queries** (Should all work)
- "How much is the fare?"
- "What's the price to Mysore?"
- "Fare to Bangalore?"
- "Cost from Bangalore to Hassan?"
- "How much does it cost?"

### **Tracking Queries** (Should all work)
- "Track KA-01-AB-2024"
- "Where is bus KA-01-AB-2024?"
- "Live location of KA-01-AB-2024"
- "Track bus"

### **Complaint Queries** (Should all work)
- "The bus was dirty"
- "I want to complain"
- "The driver was rude"
- "Bus arrived late"
- "Poor service"

---

## 📊 Expected Database Responses

### **Current Test Data**
- ✅ 16 drivers registered
- ✅ 3 sample drivers with assignments
- ✅ 507 schedules in database
- ✅ Multiple routes (Bangalore → Mysore, Hassan, etc.)
- ✅ Real bus numbers in format KA-XX-XX-XXXX

### **Sample Bus Numbers**
- KA-01-AB-2024
- KA-01-CD-2025
- KA-01-EF-2026

### **Sample Routes**
- Bangalore → Mysore
- Bangalore → Hassan
- Bangalore → Tumkur
- Mysore → Bangalore
- Hassan → Bangalore

---

## ⚙️ Backend Endpoint Details

### **Endpoint: POST /api/chatbot/message**

**Request Format:**
```json
{
  "message": "When is next bus to Mysore?"
}
```

**Response Format (Success):**
```json
{
  "success": true,
  "data": {
    "intent": "NEXT_BUS",
    "message": "Found 5 buses available:\n1. 🚌 Bus KA-01-AB-2024...",
    "buses": [
      {
        "busNumber": "KA-01-AB-2024",
        "route": "Bangalore to Mysore",
        "departureTime": "2026-02-05T14:30:00",
        "arrivalTime": "2026-02-05T17:15:00",
        "fare": 150,
        "type": "AC Sleeper",
        "status": "ASSIGNED"
      }
    ]
  }
}
```

**Response Format (Error):**
```json
{
  "success": false,
  "error": "Unable to process your message"
}
```

---

## 🐛 Troubleshooting

### **Problem: "Error processing message"**
- ✅ Check if backend server is running on localhost:3000
- ✅ Verify MySQL database is connected
- ✅ Check browser console for detailed error message

### **Problem: "No buses found"**
- ✅ The query might be outside the 2-hour window
- ✅ Try with different destination city
- ✅ Check if database has schedules for that route
- ✅ Verify bus status is ASSIGNED or IN_PROGRESS

### **Problem: "Unable to track bus"**
- ✅ Verify bus number format (e.g., KA-01-AB-2024)
- ✅ Check if bus exists in buses table
- ✅ Ensure bus_tracking table has location data

### **Problem: Chat button not appearing**
- ✅ Refresh the page
- ✅ Check if logged in (button only shows for authenticated users)
- ✅ Look at bottom-left of home screen
- ✅ Check browser console for Flutter errors

---

## 📝 API Testing Tools

### **Using cURL (from terminal)**
```bash
curl -X POST http://localhost:3000/api/chatbot/message \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_JWT_TOKEN" \
  -d '{"message": "When is next bus to Mysore?"}'
```

### **Using Postman**
1. Set method to POST
2. URL: `http://localhost:3000/api/chatbot/message`
3. Headers:
   - Content-Type: application/json
   - Authorization: Bearer [JWT_TOKEN]
4. Body (raw JSON):
   ```json
   {"message": "When is next bus to Mysore?"}
   ```
5. Send

### **Using Browser DevTools**
1. Open chatbot
2. Open DevTools (F12)
3. Go to Network tab
4. Type a message
5. Look for POST request to `/api/chatbot/message`
6. Click it and view Request/Response

---

## ✅ Verification Checklist

Before considering testing complete:

- [ ] ChatBot button appears on home screen
- [ ] ChatBot screen opens when clicked
- [ ] Can type and send messages
- [ ] Typing indicator shows while processing
- [ ] Responses appear in chat bubbles
- [ ] Next bus query returns actual buses from database
- [ ] Fare query returns pricing information
- [ ] Bus tracking returns location data
- [ ] Complaint registration creates ticket number
- [ ] Help command shows all features
- [ ] Multiple queries work in same session
- [ ] Chat remains functional after multiple messages
- [ ] No console errors or crashes
- [ ] Response time is reasonable (< 3 seconds)
- [ ] Messages are properly formatted with emojis

---

## 📱 Mobile Testing

### **On Mobile/Tablet**
1. Open https://ksrtc-7d553.web.app on mobile browser
2. Login with credentials
3. ChatBot button should be accessible
4. Chat interface should be responsive
5. Messages should scroll smoothly
6. Input field should be keyboard-friendly

### **Responsive Design**
- ✅ Chat bubbles adapt to screen width
- ✅ Input field stays at bottom
- ✅ Typing indicator is visible
- ✅ Messages are readable on small screens

---

## 🎯 Success Criteria

### **ChatBot is Working Perfectly When:**

1. ✅ User can ask "When is next bus to Mysore?" and get real buses
2. ✅ Response shows bus number, time, and fare
3. ✅ User can ask "How much to Bangalore?" and get fares
4. ✅ User can track buses by number
5. ✅ User can register complaints
6. ✅ Chat interface is responsive and professional
7. ✅ No errors or crashes
8. ✅ Response time is under 3 seconds
9. ✅ Emojis display correctly
10. ✅ Multiple conversations work smoothly

---

## 📞 Support

If you encounter any issues:

1. **Check Backend**: Is server running on port 3000?
2. **Check Database**: Is MySQL database connected?
3. **Check Browser Console**: Look for JavaScript errors
4. **Check Network Tab**: See what response backend is sending
5. **Test Endpoint Directly**: Use cURL or Postman to test `/api/chatbot/message`

---

## 🎊 You're All Set!

The ChatBot is fully functional and deployed! Users can now get real-time bus information by just asking the ChatBot assistant.

**Happy Testing! 🚌💬**

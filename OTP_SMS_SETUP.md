# OTP SMS deployment (Customer + Admin)

1. In Supabase Dashboard, open **Edge Functions → Secrets**.
2. Add these secrets (never put the Auth Token in frontend code):
   - `TWILIO_ACCOUNT_SID`
   - `TWILIO_AUTH_TOKEN`
   - `TWILIO_PHONE_NUMBER`
   - `ADMIN_PHONE_NUMBER` — admin's mobile number (10 digits for India, or E.164 such as +919876543210).
3. Deploy/redeploy the `send-sms` Edge Function from `Supabase/supabase/functions/send-sms`.
4. Deploy the updated website build.
5. Test:
   - Change a service request to **Completed**: customer receives the customer OTP SMS.
   - Press the **OTP** action: admin receives the admin override OTP SMS.
   - Enter the received code in the OTP dialog.

The admin phone number is resolved inside the Edge Function, not embedded in the website bundle. Admin override OTP is no longer displayed in the browser. Both codes expire after 30 minutes according to the database OTP functions.

India delivery depends on SMS provider account permissions, approved sender/template, DLT compliance, and destination permissions. Never share Twilio Auth Token or service-role keys.

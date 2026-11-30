# Technician assignment, customer OTP and completion flow

## What changed
- When a technician is selected/saved on a service request, the app generates a customer completion OTP in Supabase.
- The customer receives an English SMS confirming that a technician has been assigned, including the technician's name/mobile number and the completion OTP.
- The assigned technician receives an SMS with the customer's name, mobile, full address, area, machine/product, products, request type, issue/installation notes and scheduled time.
- Selecting **Completed** does not immediately complete the request. It opens the OTP verification dialog. The request becomes Completed only after the correct customer OTP is entered and verified by the database.
- If the assignment OTP has expired (30 minutes), the app generates and sends a fresh OTP when the admin tries to complete the request.

## Deploy
1. Deploy the updated website build from this ZIP.
2. Ensure Supabase Edge Function `send-sms` is deployed.
3. Ensure these Edge Function secrets exist: `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_PHONE_NUMBER`, `ADMIN_PHONE_NUMBER`.
4. Ensure the latest SQL schema/migrations with `issue_service_otp` and `verify_service_otp` have been run.

## Test
1. Open a service request and choose a technician in the Assigned technician column.
2. Confirm the customer receives the assignment + OTP SMS.
3. Confirm the technician receives the full customer/job details SMS.
4. Change status to Completed. Enter the OTP received by the customer.
5. Verify the request changes to Completed only after successful OTP verification.

SMS delivery in India depends on the Twilio account's enabled destination, sender configuration, approved template and applicable DLT requirements. The app can only report delivery submission; check Twilio logs for final carrier delivery.

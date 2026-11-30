# ZeroH Pure Water Solution – Customer & Service Management

A React + Vite + Supabase application with Hindi/English interface.

## Features
- Admin sign-in through Supabase Auth
- Dashboard totals for customers, pending/completed requests and technicians
- Customer create, edit, search, area filter, click-to-call and delete
- Customer deletion confirmation; the existing database foreign key uses `ON DELETE CASCADE`, so linked service requests are deleted too
- Installation/service scheduling with date and time, technician assignment, search and filters
- SMS notifications to customers and technicians on assignment; customer OTP SMS for case completion
- OTP-gated case closure with a separate admin-generated OTP override (30-minute expiry)
- Service request deletion and CSV export
- Technician create and delete
- Area-wise customer and service reports
- Complete searchable product catalogue (193 products) with category, vertical, MRP and dealer price from the supplied price list effective 20 May 2026
- Product-name autocomplete when adding or editing a customer; selected product is saved in the customer machine/product field
- CSV export for customers and service requests
- Responsive layout and Hindi/English language switch

## Product catalogue

The searchable catalogue is stored locally in `src/products.json`, so no additional database migration is required. Customer machine/product selection uses the same catalogue. Product prices are transcribed from the supplied PDF; verify the latest company price circular before quoting customers.

## Setup
1. Create a Supabase project.
2. Copy `.env.example` to `.env` and fill in the Supabase Project URL and anon/publishable key.
3. Run `Supabase/repair_existing_database.sql` in the Supabase SQL Editor first. It safely adds all columns used by the current app (including `customers.products` and `service_requests.scheduled_at`) and refreshes the schema cache. Then run `Supabase/schema.sql` to install/refresh the OTP functions, policies and completion guard.
4. Deploy `supabase/functions/send-sms` as a Supabase Edge Function.
5. Set the Edge Function secrets: `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, and `TWILIO_PHONE_NUMBER` (a Twilio-enabled sender), and `ADMIN_PHONE_NUMBER` (the admin's 10-digit Indian mobile or E.164 number). For Indian mobile numbers, the function adds `+91` to 10-digit numbers. Your Twilio account and applicable India SMS regulations/template requirements must permit delivery.
6. Create an admin user in Supabase Authentication.
7. Install and run:

```bash
npm install
npm run dev
```

For a production build, run `npm run build`.

Only use the Supabase anon/publishable key in the browser. Never place the service-role key in `.env` or frontend code.

## Important deletion behavior
Deleting a customer permanently deletes that customer's linked service requests because the `service_requests.customer_id` foreign key is configured with `ON DELETE CASCADE`. The app asks for confirmation before deletion. Export a CSV backup first if the records may be needed later.


## SMS and OTP workflow
- A scheduled date/time is required when creating an installation or service request.
- Assigning a technician sends the technician the customer's name, mobile, address, area, product and job details, and sends the customer the technician's name/mobile and appointment details.
- Changing a case status to `Completed` starts a 6-digit customer OTP (30-minute expiry), sends it to the customer, and leaves the case `In progress` until an authorized staff member verifies it.
- The `OTP` action in the request list generates a separate admin override OTP and sends it by SMS to `ADMIN_PHONE_NUMBER`; enter the received code in the OTP dialog to complete the case.
- OTP hashes are stored in the database; the plaintext code is returned only at generation time. Do not share admin override codes outside authorized staff.
- SMS delivery requires valid Twilio credentials, a sender number, and `ADMIN_PHONE_NUMBER` for admin OTP delivery. Without them, database workflows still operate, but SMS will fail and the app will display an error.

## Fix existing database: `customers_1.products does not exist`
If the app shows this error, the live Supabase database is missing the `products` column (the `customers_1` name is an automatically generated relationship alias; the actual table is `public.customers`). Open Supabase Dashboard → SQL Editor and run `Supabase/repair_existing_database.sql` from this ZIP, then reload the website. This consolidated repair also fixes missing `service_requests.scheduled_at` and other app-used columns. This adds the column safely without deleting existing customer records and refreshes the API schema cache.

## Customer multiple products
Customer records support a `products` JSONB array. Each entry stores `product`, `model`, and `quantity`. The customer form supports adding/removing multiple product rows; CSV customer export includes each product, model, and quantity. Technician/customer assignment SMS includes the complete product list.

Run the updated `schema.sql` in Supabase SQL Editor to add the `customers.products` column. Existing customers remain compatible: if their products array is empty, the app displays their legacy `machine` value as one product with quantity 1.

## PDF invoices
The application does not automatically generate a combined/total PDF invoice for each customer. Saving or editing a customer only stores customer and product information; it does not create an invoice or PDF.


## Repairing an existing Supabase database
If the website reports a missing-column or schema-cache error, run `Supabase/repair_existing_database.sql` in the Supabase SQL Editor. It is designed to be repeatable and does not delete customer, technician, or service-request rows. Then run `Supabase/schema.sql` to ensure the OTP workflow, policies and completion guard are installed. After both scripts finish, wait a few seconds and reload the website.


See `ASSIGNMENT_OTP_FLOW.md` for the technician assignment SMS, customer completion OTP, technician job-details SMS, and OTP-gated completion workflow.


## ZeroH AutoSoft website updates
- Page title and dashboard identity updated to ZeroH AutoSoft.
- Supplied ZeroH AutoSoft campaign image added as a top banner.
- Website link: https://www.zerohpurewater.com/
- Customer care and WhatsApp: +91 63882 35630.
- Email: zerohpurewater@gmail.com.
- Contact links use phone, WhatsApp and email actions.
- No embedded video player or video asset was present in the supplied source archive, so there was no lower-page video component to remove.

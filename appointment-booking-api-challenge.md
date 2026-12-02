# Coding Challenge #01: Appointment Booking API

**Level:** Mid-level Ruby on Rails\
**Target duration:** 90 minutes\
**Stack:** Ruby on Rails, PostgreSQL, RSpec\
**Format:** Solo live-coding practice

## Your mission

Build a REST API for a platform where customers can schedule
appointments with professionals.

A professional can have multiple appointments throughout the day.
Customers can book available time slots, cancel appointments, and list
their bookings.

The central business rule is:

> A professional cannot have two scheduled appointments that overlap in
> time.

Your goal is to implement the API, cover the important behavior with
automated tests, and make sensible engineering decisions within the time
limit.

------------------------------------------------------------------------

## 1. Functional requirements

### 1.1 Data model

Create these models:

**User** - `name` - `email`

**Professional** - `name` - `email`

**Appointment** - `user_id` - `professional_id` - `starts_at` -
`ends_at` - `status`

Appointment statuses: - `scheduled` - `cancelled`

Relationships: - A user has many appointments. - A professional has many
appointments. - An appointment belongs to a user and a professional.

Use appropriate database column types, null constraints, foreign keys,
and indexes where sensible.

### 1.2 API endpoints

  Method    Endpoint                     Purpose
  --------- ---------------------------- -----------------------
  `POST`    `/appointments`              Create an appointment
  `GET`     `/appointments`              List appointments
  `GET`     `/appointments/:id`          Show an appointment
  `PATCH`   `/appointments/:id/cancel`   Cancel an appointment

#### Create appointment

Example request:

``` json
{
  "appointment": {
    "user_id": 1,
    "professional_id": 1,
    "starts_at": "2026-12-10T10:00:00Z",
    "ends_at": "2026-12-10T11:00:00Z"
  }
}
```

Expected behavior: - The referenced user and professional must exist. -
The start time must be before the end time. - Appointments cannot be
scheduled in the past. - A professional cannot have overlapping
scheduled appointments. - A successful request returns HTTP `201`.

Choose and consistently apply appropriate JSON response formats and
error status codes.

#### List appointments

`GET /appointments`

Expected behavior: - Return appointments. - Support filtering by
`professional_id`. - Support filtering by `user_id`. - Support filtering
by `status`. - Order results by `starts_at` ascending.

Pagination is optional.

#### Show appointment

`GET /appointments/:id`

Expected behavior: - Return the requested appointment. - Return HTTP
`404` if it does not exist.

#### Cancel appointment

`PATCH /appointments/:id/cancel`

Expected behavior: - Change the appointment status to `cancelled`. -
Cancelled appointments no longer block a time slot. - Reject attempts to
cancel an already-cancelled appointment.

------------------------------------------------------------------------

## 2. Business rules and edge cases

Use these expected outcomes as acceptance criteria:

  -----------------------------------------------------------------------
  Scenario                            Expected result
  ----------------------------------- -----------------------------------
  Start time is after end time        Reject

  Start time equals end time          Reject

  Appointment is in the past          Reject

  Same professional, overlapping time Reject

  Same professional, non-overlapping  Allow
  time                                

  Different professionals, same time  Allow

  Existing appointment is cancelled   Its time slot can be booked again

  User does not exist                 Reject

  Professional does not exist         Reject

  Appointment is cancelled twice      Reject

  New appointment starts exactly when Allow
  another ends                        
  -----------------------------------------------------------------------

### Think carefully about time overlap

Consider an existing appointment from 10:00 to 11:00. What should happen
when a new appointment is:

-   10:30--11:30 --- reject
-   09:30--10:30 --- reject
-   10:00--11:00 --- reject
-   11:00--12:00 --- allow

The final case is adjacent, not overlapping. Work out the query or logic
that correctly handles these cases. The implementation is part of the
challenge.

------------------------------------------------------------------------

## 3. Technical requirements

Use:

  Technology        Requirement
  ----------------- ------------------------
  Ruby              Your installed version
  Rails             API mode preferred
  Database          PostgreSQL
  Tests             RSpec
  API responses     JSON
  Version control   Git

You may use standard Rails conventions, ActiveRecord, migrations, model
validations, controllers, and service objects if you think they are
appropriate.

You decide how to structure the application. Keep the solution
proportionate to a 90-minute interview exercise.

### Constraints for this practice

-   Avoid installing unnecessary gems.
-   Do not copy an existing solution.
-   Do not over-engineer the architecture.
-   Do not spend too long designing before you start implementing.
-   Use the documentation and tools you would normally have in an
    interview.
-   If you make a trade-off to stay within the time limit, be ready to
    explain it.

------------------------------------------------------------------------

## 4. Suggested automated tests

Write automated tests for the important behavior.

### Appointment creation

-   Creates a valid appointment.
-   Rejects invalid time ranges.
-   Rejects appointments in the past.
-   Rejects overlapping appointments for the same professional.
-   Allows adjacent appointments.
-   Allows appointments with different professionals.
-   Rejects nonexistent users and professionals.

### Appointment cancellation

-   Successfully cancels an appointment.
-   Rejects a second cancellation.
-   Allows a new appointment in the previously occupied time slot.

### Appointment listing

-   Returns appointments.
-   Filters by professional.
-   Filters by user.
-   Filters by status.
-   Orders results by start time.

You do not need to test every possible permutation, but cover the core
business rules and important edge cases.

------------------------------------------------------------------------

## 5. Repository setup

Create a new repository. For example:

``` bash
mkdir appointment-booking-api
cd appointment-booking-api

git init

rails new . --api -d postgresql
```

Add RSpec to your `Gemfile`:

``` ruby
group :development, :test do
  gem "rspec-rails"
end
```

Install dependencies and generate the RSpec setup:

``` bash
bundle install
rails generate rspec:install

rails db:create
```

Make an initial commit:

``` bash
git add .
git commit -m "Initial Rails API setup"
```

A possible structure (not mandatory):

``` text
app/
  controllers/
    appointments_controller.rb
  models/
    user.rb
    professional.rb
    appointment.rb

spec/
  models/
  requests/
```

If your local Rails setup requires a different project-generation
command or configuration, use what works and note it.

------------------------------------------------------------------------

## 6. Time plan

The target is 90 minutes. Use this as a guide, not as a reason to
abandon a sensible implementation midway.

  Phase                                       Suggested time
  ----------------------------------------- ----------------
  Understand requirements and setup                   10 min
  Database models and associations                    15 min
  Appointment creation and business logic             25 min
  API endpoints and filtering                         15 min
  RSpec coverage                                      20 min
  Final checks and refactoring                         5 min
  **Total**                                       **90 min**

Start your timer when you begin the actual challenge. If setup takes
longer than expected, record that honestly.

------------------------------------------------------------------------

## 7. Evaluation criteria

Your solution will be reviewed against this rubric:

  Area                                  Weight
  --------------------------------- ----------
  Requirements understanding               10%
  Code structure and design                15%
  Ruby and Rails knowledge                 20%
  Business logic correctness               20%
  Testing and RSpec coverage               15%
  Database design and performance          10%
  Communication and trade-offs             10%
  **Total**                           **100%**

The review will consider more than whether the happy path works. Be
prepared to explain:

-   Why you chose your model associations and validations.
-   How your overlap detection works.
-   Whether your solution is safe if two booking requests arrive
    concurrently.
-   Whether database constraints or indexes would strengthen the design.
-   How you avoid N+1 queries where relevant.
-   How you handle invalid parameters and missing records.
-   Why business logic belongs where you placed it.

Concurrency and database-level protection are useful stretch discussion
topics. Do not let them consume the whole exercise before the core API
works.

------------------------------------------------------------------------

## 8. Rules for the practice session

1.  Start a 90-minute timer when you are ready.
2.  Create the repository and commit your work as you progress.
3.  Work independently; do not ask an AI to generate the implementation.
4.  If you get stuck, make a reasonable decision and continue.
5.  Do not aim for perfection. Aim for a correct, clear, tested
    solution.
6.  Keep track of anything you did not finish or had to simplify.

When you finish, bring back:

-   Your GitHub repository URL, or upload a ZIP of the project.
-   Your actual elapsed time.
-   Any requirements you did not implement.
-   The parts you found difficult.
-   Any decisions or trade-offs you want to discuss.

------------------------------------------------------------------------

## 9. Review session

After you share your implementation, the review will simulate a
technical interview:

1.  Review the project structure and database design.
2.  Run through the API behavior and tests.
3.  Inspect correctness, edge cases, and possible bugs.
4.  Discuss Rails and Ruby idioms.
5.  Review query performance and concurrency considerations.
6.  Identify improvements and explain their trade-offs.
7.  Give an interview-style score out of 100, with concrete feedback.

**Remember:** prioritize correct business logic, meaningful tests,
readable code, and sound engineering decisions over complicated
architecture.

Good luck!

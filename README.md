# DataBase_Project

# Marmara Gift Sleigh (Marmara Hediye Kızağı)

An enterprise-grade relational database platform for structured secret gift exchanges, hierarchical preference matching, anonymized chat, and verified physical handoffs.

## Overview

**Marmara Gift Sleigh** replaces blind gift exchanges with a preference-driven matching workflow backed by a normalized SQL Server architecture (`GizliHediyelesmeDB`). Participants specify granular gift interests across a multi-level category tree, assign priority weights and notes, coordinate meeting logistics through masked identities and unique animal meeting phrases, and confirm delivery using verification codes.

## Key Capabilities

- **Hierarchical Gift Taxonomy:** Self-referencing `Categories` structure supporting multi-depth branches (e.g., `Oyun -> Konsol Oyunu -> Hikayeli RPG Oyunu`) paired with priority ratings (`1–5`) and custom notes in `User_Preferences`.
- **Cycle-Safe Assignment Rules:** Relational constraints in `Matches` enforce `giver_id <> receiver_id` and uniqueness per event for givers, receivers, and meeting keywords (`Meeting_Keywords`).
- **Privacy-Preserving Messaging:** The `vw_AnonymousMatchChat` view exposes initials and gender rather than full names during meeting coordination.
- **Transactional Delivery Verification:** The `sp_VerifyGiftExchange` stored procedure and `TRY/CATCH` transaction blocks validate verification codes, mark exchanges as completed, and record notification audit entries (`Notification_Logs`).

## Database Architecture

The schema is normalized to **3NF / BCNF** across nine core tables:

| Table | Primary Key | Key Constraints & Relationships | Purpose |
| :--- | :--- | :--- | :--- |
| `Users` | `user_id` | `UQ` on `email`, `CK` on `gender`, `DF` on `created_at` | Stores participant profiles, cities, contact details, and credentials. |
| `Categories` | `category_id` | Self-referencing `FK` (`parent_id`), `CK` on `level_depth` | Maintains the multi-level gift category hierarchy. |
| `User_Preferences` | `preference_id` | `FK` to `Users` & `Categories`, `UQ` (`user_id`, `category_id`), `CK` (`1..5`) | Captures weighted category preferences and gift notes. |
| `Events` | `event_id` | `CK` on `status` (`OPEN`, `MATCHED`, `CLOSED`) & chronological dates | Manages event windows for registration, matching, and delivery. |
| `Event_Participants` | `participant_id` | `FK` to `Events` & `Users`, `UQ` (`event_id`, `user_id`) | Tracks event enrollment and matching pool status. |
| `Meeting_Keywords` | `keyword_id` | `UQ` on `phrase`, `DF` on `is_active` | Provides unique animal phrases for in-person meetups. |
| `Matches` | `match_id` | `FK` to `Events`, `Meeting_Keywords`, and `Users` (`giver_id`, `receiver_id`), `CK` (`giver_id <> receiver_id`) | Records directional gift assignments, verification codes, and completion timestamps. |
| `Messages` | `message_id` | `FK` to `Matches` & `Users` (`sender_id`) | Stores coordination messages between matched participants. |
| `Notification_Logs` | `log_id` | `FK` to `Users` & `Matches`, `CK` on `status` | Logs email notifications and delivery status outcomes. |

CREATE DATABASE GizliHediyelesmeDB;
GO
USE GizliHediyelesmeDB;
GO

CREATE TABLE Users (
    user_id INT NOT NULL,
    first_name NVARCHAR(50) NOT NULL,
    last_name NVARCHAR(50) NOT NULL,
    email VARCHAR(120) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    gender NVARCHAR(25) NOT NULL,
    city NVARCHAR(50) NOT NULL,
    created_at DATETIME2 NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT GETDATE(),
    CONSTRAINT PK_Users PRIMARY KEY (user_id),
    CONSTRAINT UQ_Users_Email UNIQUE (email),
    CONSTRAINT CK_Users_Gender CHECK (gender IN (N'Kadın', N'Erkek', N'Belirtmek İstemiyor'))
);

CREATE TABLE Categories (
    category_id INT NOT NULL,
    parent_id INT NULL,
    name NVARCHAR(100) NOT NULL,
    level_depth TINYINT NOT NULL,
    description NVARCHAR(255) NULL,
    CONSTRAINT PK_Categories PRIMARY KEY (category_id),
    CONSTRAINT FK_Categories_Parent FOREIGN KEY (parent_id) REFERENCES Categories(category_id),
    CONSTRAINT CK_Categories_Depth CHECK (level_depth >= 1)
);

CREATE TABLE User_Preferences (
    preference_id INT NOT NULL,
    user_id INT NOT NULL,
    category_id INT NOT NULL,
    priority_level TINYINT NOT NULL,
    custom_note NVARCHAR(300) NULL,
    CONSTRAINT PK_User_Preferences PRIMARY KEY (preference_id),
    CONSTRAINT FK_UserPreferences_Users FOREIGN KEY (user_id) REFERENCES Users(user_id),
    CONSTRAINT FK_UserPreferences_Categories FOREIGN KEY (category_id) REFERENCES Categories(category_id),
    CONSTRAINT CK_UserPreferences_Priority CHECK (priority_level BETWEEN 1 AND 5),
    CONSTRAINT UQ_UserPreferences_UserCategory UNIQUE (user_id, category_id)
);

CREATE TABLE Events (
    event_id INT NOT NULL,
    title NVARCHAR(120) NOT NULL,
    registration_deadline DATETIME2 NOT NULL,
    match_date DATETIME2 NOT NULL,
    exchange_deadline DATETIME2 NOT NULL,
    status VARCHAR(20) NOT NULL CONSTRAINT DF_Events_Status DEFAULT 'OPEN',
    CONSTRAINT PK_Events PRIMARY KEY (event_id),
    CONSTRAINT CK_Events_Status CHECK (status IN ('OPEN', 'MATCHED', 'CLOSED'))
);

CREATE TABLE Event_Participants (
    participant_id INT NOT NULL,
    event_id INT NOT NULL,
    user_id INT NOT NULL,
    joined_at DATETIME2 NOT NULL CONSTRAINT DF_EventParticipants_JoinedAt DEFAULT GETDATE(),
    is_matched BIT NOT NULL CONSTRAINT DF_EventParticipants_IsMatched DEFAULT 0,
    CONSTRAINT PK_Event_Participants PRIMARY KEY (participant_id),
    CONSTRAINT FK_EventParticipants_Events FOREIGN KEY (event_id) REFERENCES Events(event_id),
    CONSTRAINT FK_EventParticipants_Users FOREIGN KEY (user_id) REFERENCES Users(user_id),
    CONSTRAINT UQ_EventParticipants_EventUser UNIQUE (event_id, user_id)
);

CREATE TABLE Meeting_Keywords (
    keyword_id INT NOT NULL,
    phrase NVARCHAR(60) NOT NULL,
    is_active BIT NOT NULL CONSTRAINT DF_MeetingKeywords_IsActive DEFAULT 1,
    CONSTRAINT PK_Meeting_Keywords PRIMARY KEY (keyword_id),
    CONSTRAINT UQ_MeetingKeywords_Phrase UNIQUE (phrase)
);

CREATE TABLE Matches (
    match_id INT NOT NULL,
    event_id INT NOT NULL,
    giver_id INT NOT NULL,
    receiver_id INT NOT NULL,
    keyword_id INT NOT NULL,
    verification_code VARCHAR(12) NOT NULL,
    is_completed BIT NOT NULL CONSTRAINT DF_Matches_IsCompleted DEFAULT 0,
    completed_at DATETIME2 NULL,
    CONSTRAINT PK_Matches PRIMARY KEY (match_id),
    CONSTRAINT FK_Matches_Events FOREIGN KEY (event_id) REFERENCES Events(event_id),
    CONSTRAINT FK_Matches_Giver FOREIGN KEY (giver_id) REFERENCES Users(user_id),
    CONSTRAINT FK_Matches_Receiver FOREIGN KEY (receiver_id) REFERENCES Users(user_id),
    CONSTRAINT FK_Matches_Keywords FOREIGN KEY (keyword_id) REFERENCES Meeting_Keywords(keyword_id),
    CONSTRAINT UQ_Matches_VerificationCode UNIQUE (verification_code),
    CONSTRAINT UQ_Matches_EventGiver UNIQUE (event_id, giver_id),
    CONSTRAINT UQ_Matches_EventReceiver UNIQUE (event_id, receiver_id),
    CONSTRAINT UQ_Matches_EventKeyword UNIQUE (event_id, keyword_id),
    CONSTRAINT CK_Matches_DifferentUsers CHECK (giver_id <> receiver_id)
);

CREATE TABLE Messages (
    message_id INT NOT NULL,
    match_id INT NOT NULL,
    sender_id INT NOT NULL,
    message_text NVARCHAR(MAX) NOT NULL,
    sent_at DATETIME2 NOT NULL CONSTRAINT DF_Messages_SentAt DEFAULT GETDATE(),
    is_read BIT NOT NULL CONSTRAINT DF_Messages_IsRead DEFAULT 0,
    CONSTRAINT PK_Messages PRIMARY KEY (message_id),
    CONSTRAINT FK_Messages_Matches FOREIGN KEY (match_id) REFERENCES Matches(match_id),
    CONSTRAINT FK_Messages_Sender FOREIGN KEY (sender_id) REFERENCES Users(user_id)
);

CREATE TABLE Notification_Logs (
    log_id INT NOT NULL,
    user_id INT NOT NULL,
    match_id INT NOT NULL,
    notification_type VARCHAR(40) NOT NULL,
    sent_at DATETIME2 NOT NULL CONSTRAINT DF_NotificationLogs_SentAt DEFAULT GETDATE(),
    status VARCHAR(20) NOT NULL CONSTRAINT DF_NotificationLogs_Status DEFAULT 'PENDING',
    CONSTRAINT PK_Notification_Logs PRIMARY KEY (log_id),
    CONSTRAINT FK_NotificationLogs_Users FOREIGN KEY (user_id) REFERENCES Users(user_id),
    CONSTRAINT FK_NotificationLogs_Matches FOREIGN KEY (match_id) REFERENCES Matches(match_id),
    CONSTRAINT CK_NotificationLogs_Status CHECK (status IN ('SENT', 'FAILED', 'PENDING'))
);

ALTER TABLE Users
ADD phone_number VARCHAR(20) NULL;

ALTER TABLE User_Preferences
ALTER COLUMN custom_note NVARCHAR(500) NULL;

ALTER TABLE Events
ADD CONSTRAINT CK_Events_DateOrder CHECK (match_date > registration_deadline AND exchange_deadline > match_date);

CREATE TABLE Draft_Keyword_Pool (
    draft_id INT NOT NULL CONSTRAINT PK_DraftKeywordPool PRIMARY KEY,
    phrase NVARCHAR(60) NOT NULL
);

INSERT INTO Draft_Keyword_Pool (draft_id, phrase) VALUES (1, N'Gümüş Tilki'), (2, N'Mavi Balina');

TRUNCATE TABLE Draft_Keyword_Pool;

DROP TABLE Draft_Keyword_Pool;

INSERT INTO Users (user_id, first_name, last_name, email, password_hash, gender, city, created_at, phone_number) VALUES
(1, N'Ahmet', N'Yılmaz', 'ahmet.yilmaz@edu.tr', 'hash_9a8b7c1', N'Erkek', N'İstanbul', '2026-11-10 10:15:00', '05321001122'),
(2, N'Zeynep', N'Kaya', 'zeynep.kaya@edu.tr', 'hash_4d5e6f2', N'Kadın', N'İstanbul', '2026-11-10 11:20:00', '05332002233'),
(3, N'Mert', N'Demir', 'mert.demir@edu.tr', 'hash_7g8h9i3', N'Erkek', N'İstanbul', '2026-11-11 14:05:00', NULL),
(4, N'Elif', N'Şahin', 'elif.sahin@edu.tr', 'hash_1j2k3l4', N'Kadın', N'İstanbul', '2026-11-12 09:40:00', '05354004455'),
(5, N'Can', N'Öztürk', 'can.ozturk@edu.tr', 'hash_5m6n7o5', N'Erkek', N'Ankara', '2026-11-12 16:50:00', NULL),
(6, N'Selin', N'Arslan', 'selin.arslan@edu.tr', 'hash_8p9q0r6', N'Kadın', N'Ankara', '2026-11-13 18:10:00', '05366006677');

INSERT INTO Categories (category_id, parent_id, name, level_depth, description) VALUES
(1, NULL, N'Oyun', 1, N'Dijital ve fiziksel tüm oyun türleri'),
(2, 1, N'Konsol Oyunu', 2, N'PlayStation, Xbox ve Nintendo platform oyunları'),
(3, 2, N'Hikayeli RPG Oyunu', 3, N'Tek oyunculu, senaryo odaklı rol yapma oyunları'),
(4, 1, N'Kutu Oyunu', 2, N'Arkadaş gruplarıyla oynanan masaüstü strateji ve parti oyunları'),
(5, NULL, N'Kitap', 1, N'Edebiyat, bilim ve çizgi roman türleri'),
(6, 5, N'Bilim Kurgu Romanı', 2, N'Distopya ve uzay temalı bilim kurgu eserleri'),
(7, NULL, N'Kahve ve Ekipman', 1, N'Nitelikli çekirdek kahveler ve demleme aksesuarları'),
(8, 7, N'V60 Demleme Ekipmanı', 2, N'Pour-over filtre kahve ekipmanları ve filtre kağıtları');

INSERT INTO User_Preferences (preference_id, user_id, category_id, priority_level, custom_note) VALUES
(1, 1, 3, 5, N'PS5 için hikayeli tek kişilik oyunlar tercih ederim, korku türü hariç.'),
(2, 1, 6, 4, N'Isaac Asimov veya Frank Herbert tarzı klasikler olabilir.'),
(3, 2, 4, 5, N'2-4 kişilik strateji kutu oyunlarını çok severim.'),
(4, 2, 8, 3, N'Hario V60 02 uyumlu seramik dripper veya filtre kahve çekirdeği.'),
(5, 3, 3, 5, N'Open-world hikayeli konsol oyunları ilgimi çeker.'),
(6, 4, 6, 5, N'Modern bilim kurgu antolojileri veya ciltli özel baskılar.'),
(7, 5, 4, 4, N'Kısa sürede öğrenilen kart ve kutu oyunları.'),
(8, 6, 8, 5, N'Etiyopya yöresel filtre kahve çekirdeği.');

INSERT INTO Events (event_id, title, registration_deadline, match_date, exchange_deadline, status) VALUES
(1, N'2027 Yılbaşı Kampüs Hediyeleşmesi', '2026-12-20 23:59:00', '2026-12-22 12:00:00', '2026-12-30 20:00:00', 'MATCHED'),
(2, N'2027 Bahar Dönemi Kitap ve Oyun Takası', '2027-03-10 23:59:00', '2027-03-12 12:00:00', '2027-03-20 20:00:00', 'OPEN');

INSERT INTO Event_Participants (participant_id, event_id, user_id, joined_at, is_matched) VALUES
(1, 1, 1, '2026-11-15 12:00:00', 1),
(2, 1, 2, '2026-11-15 13:30:00', 1),
(3, 1, 3, '2026-11-16 10:15:00', 1),
(4, 1, 4, '2026-11-16 15:45:00', 1),
(5, 2, 5, '2026-11-20 09:00:00', 0),
(6, 2, 6, '2026-11-21 11:20:00', 0);

INSERT INTO Meeting_Keywords (keyword_id, phrase, is_active) VALUES
(1, N'Gümüş Tilki', 1),
(2, N'Mavi Balina', 1),
(3, N'Kızıl Panda', 1),
(4, N'Altın Baykuş', 1),
(5, N'Zümrüt Bukalemun', 1);

INSERT INTO Matches (match_id, event_id, giver_id, receiver_id, keyword_id, verification_code, is_completed, completed_at) VALUES
(1, 1, 1, 2, 1, 'HDY-8492', 1, '2026-12-26 15:30:00'),
(2, 1, 2, 3, 2, 'HDY-3105', 1, '2026-12-27 14:10:00'),
(3, 1, 3, 4, 3, 'HDY-6741', 0, NULL),
(4, 1, 4, 1, 4, 'HDY-9520', 0, NULL);

INSERT INTO Messages (message_id, match_id, sender_id, message_text, sent_at, is_read) VALUES
(1, 1, 1, N'Merhaba! Buluşma kodumuz Gümüş Tilki. Yarın saat 15:00 merkez kütüphane önü uygun mu?', '2026-12-25 18:10:00', 1),
(2, 1, 2, N'Merhaba, 15:00 bana da uygun. Kırmızı atkım olacak, görüşmek üzere!', '2026-12-25 18:24:00', 1),
(3, 2, 2, N'Selam, kodumuz Mavi Balina. Cuma öğlen yemekhane çıkışında hediyeni verebilirim.', '2026-12-26 11:05:00', 1),
(4, 3, 3, N'Merhaba, Kızıl Panda koduyla eşleştik. Pazartesi 16:00 öğrenci merkezi uygun mudur?', '2026-12-27 09:45:00', 0);

INSERT INTO Notification_Logs (log_id, user_id, match_id, notification_type, sent_at, status) VALUES
(1, 1, 1, 'MATCH_ASSIGNED_GIVER', '2026-12-22 12:01:05', 'SENT'),
(2, 2, 1, 'MATCH_ASSIGNED_RECEIVER', '2026-12-22 12:01:06', 'SENT'),
(3, 2, 1, 'EXCHANGE_VERIFIED', '2026-12-26 15:30:12', 'SENT'),
(4, 2, 2, 'MATCH_ASSIGNED_GIVER', '2026-12-22 12:01:08', 'SENT'),
(5, 3, 3, 'MATCH_ASSIGNED_GIVER', '2026-12-22 12:01:10', 'SENT'),
(6, 4, 4, 'MATCH_ASSIGNED_GIVER', '2026-12-22 12:01:12', 'FAILED');

SELECT 
    up.preference_id,
    u.first_name + N' ' + u.last_name AS kullanici,
    c.name AS kategori_adi,
    up.priority_level,
    up.custom_note
FROM User_Preferences up
JOIN Users u ON up.user_id = u.user_id
JOIN Categories c ON up.category_id = c.category_id
WHERE up.user_id = 1
ORDER BY up.priority_level DESC;

SELECT DISTINCT city
FROM Users
ORDER BY city ASC;

SELECT 
    m.match_id,
    LEFT(g.first_name, 1) + N'. ' + LEFT(g.last_name, 1) + N'.' AS veren_bas_harf,
    g.gender AS veren_cinsiyet,
    LEFT(r.first_name, 1) + N'. ' + LEFT(r.last_name, 1) + N'.' AS alan_bas_harf,
    r.gender AS alan_cinsiyet,
    mk.phrase AS bulusma_kodu
FROM Matches m
JOIN Users g ON m.giver_id = g.user_id
JOIN Users r ON m.receiver_id = r.user_id
JOIN Meeting_Keywords mk ON m.keyword_id = mk.keyword_id
WHERE m.event_id = 1 AND m.is_completed = 0
ORDER BY m.match_id ASC;

UPDATE Matches
SET is_completed = 1,
    completed_at = '2026-12-28 16:45:00'
WHERE match_id = 3 AND verification_code = 'HDY-6741';

SELECT match_id, verification_code, is_completed, completed_at
FROM Matches
WHERE match_id = 3;

UPDATE User_Preferences
SET priority_level = 5,
    custom_note = N'Ciltli özel baskı bilim kurgu romanları önceliklidir.'
WHERE preference_id = 2 AND user_id = 1;

SELECT preference_id, user_id, category_id, priority_level, custom_note
FROM User_Preferences
WHERE preference_id = 2;

DELETE FROM Notification_Logs
WHERE log_id = 6 AND status = 'FAILED';

SELECT log_id, user_id, match_id, notification_type, status
FROM Notification_Logs;
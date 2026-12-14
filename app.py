import os
import pyodbc
import streamlit as st
import pandas as pd

st.set_page_config(
    page_title="Marmara Hediye Kızağı",
    page_icon="🛷",
    layout="wide"
)

st.markdown("""
<style>
    .main-header {
        background: linear-gradient(90deg, #8B1E24 0%, #B91C1C 100%);
        padding: 1.2rem 1.6rem;
        border-radius: 10px;
        color: white;
        margin-bottom: 1.2rem;
    }
    .main-header h1 {
        margin: 0;
        font-size: 1.7rem;
        color: white;
    }
    .main-header p {
        margin: 0.25rem 0 0 0;
        opacity: 0.92;
        font-size: 0.95rem;
    }
    .card-box {
        background-color: #FDF8F8;
        border-left: 5px solid #8B1E24;
        border-top: 1px solid #E5C6C8;
        border-right: 1px solid #E5C6C8;
        border-bottom: 1px solid #E5C6C8;
        padding: 1rem 1.2rem;
        border-radius: 8px;
        margin-bottom: 1rem;
    }
    .badge-code {
        background-color: #8B1E24;
        color: white;
        padding: 0.25rem 0.65rem;
        border-radius: 6px;
        font-weight: 700;
        font-size: 0.9rem;
    }
</style>
""", unsafe_allow_html=True)

def get_connection():
    server = st.session_state.get("db_server", r".\SQLEXPRESS")
    database = st.session_state.get("db_name", "GizliHediyelesmeDB")
    drivers = [
        "ODBC Driver 18 for SQL Server",
        "ODBC Driver 17 for SQL Server",
        "SQL Server"
    ]
    last_err = None
    for drv in drivers:
        try:
            conn_str = (
                f"DRIVER={{{drv}}};"
                f"SERVER={server};"
                f"DATABASE={database};"
                "Trusted_Connection=yes;"
                "TrustServerCertificate=yes;"
            )
            return pyodbc.connect(conn_str, timeout=3)
        except Exception as e:
            last_err = e
    raise last_err

def run_query(sql, params=None):
    with get_connection() as conn:
        cur = conn.cursor()
        cur.execute(sql, params or ())
        if cur.description:
            cols = [c[0] for c in cur.description]
            rows = cur.fetchall()
            return pd.DataFrame.from_records(rows, columns=cols)
        conn.commit()
        return None

st.markdown("""
<div class="main-header">
    <h1>🛷 Marmara Hediye Kızağı</h1>
    <p>Tercih Odaklı Gizli Hediyeleşme, Anonim Eşleşme ve Kod Doğrulama Sistemi</p>
</div>
""", unsafe_allow_html=True)

with st.sidebar:
    st.subheader("Veritabanı Bağlantısı")
    st.text_input("SQL Server Adı", value=r".\SQLEXPRESS", key="db_server")
    st.text_input("Veritabanı Adı", value="GizliHediyelesmeDB", key="db_name")
    try:
        test_df = run_query("SELECT DB_NAME() AS aktif_db, @@VERSION AS surum;")
        st.success(f"Bağlı: {test_df.iloc[0]['aktif_db']}")
    except Exception as e:
        st.error(f"Bağlantı hatası: {e}")
        st.stop()

    st.divider()
    users_df = run_query("SELECT user_id, first_name + N' ' + last_name AS full_name, city, gender FROM Users ORDER BY user_id;")
    user_map = {f"{r['user_id']} - {r['full_name']} ({r['city']})": int(r["user_id"]) for _, r in users_df.iterrows()}
    selected_label = st.selectbox("Aktif Kullanıcı Seçimi", list(user_map.keys()))
    active_user_id = user_map[selected_label]

tab1, tab2, tab3, tab4 = st.tabs([
    "🎁 Eşleşmem & Teslimat Onayı",
    "🌲 Hediye Tercihlerim (Ağaç)",
    "💬 Anonim Sohbet",
    "📊 Canlı Raporlar (SQL)"
])

with tab1:
    col_left, col_right = st.columns(2)

    with col_left:
        st.subheader("Hediye Alacağım Kişi (Giver Rolü)")
        giver_df = run_query("""
            SELECT 
                v.match_id,
                v.event_title,
                v.receiver_initials,
                v.receiver_gender,
                v.meeting_keyword,
                v.is_completed,
                m.receiver_id
            FROM vw_AnonymousMatchChat v
            JOIN Matches m ON v.match_id = m.match_id
            WHERE m.giver_id = ?
        """, (active_user_id,))

        if giver_df.empty:
            st.info("Bu kullanıcı için aktif hediye gönderimi bulunmuyor.")
        else:
            for _, row in giver_df.iterrows():
                durum_txt = "Teslim Edildi ✅" if row["is_completed"] else "Teslimat Bekleniyor ⏳"
                st.markdown(f"""
                <div class="card-box">
                    <strong>Etkinlik:</strong> {row['event_title']}<br>
                    <strong>Alıcı (Anonim):</strong> {row['receiver_initials']} ({row['receiver_gender']})<br>
                    <strong>Buluşma Kod Adı:</strong> <span class="badge-code">{row['meeting_keyword']}</span><br>
                    <strong>Durum:</strong> {durum_txt}
                </div>
                """, unsafe_allow_html=True)

                prefs_receiver = run_query("""
                    SELECT 
                        ISNULL(p.name + N' -> ', N'') + c.name AS kategori_yolu,
                        up.priority_level AS oncelik,
                        ISNULL(up.custom_note, N'-') AS ipucu_notu
                    FROM User_Preferences up
                    JOIN Categories c ON up.category_id = c.category_id
                    LEFT JOIN Categories p ON c.parent_id = p.category_id
                    WHERE up.user_id = ?
                    ORDER BY up.priority_level DESC
                """, (int(row["receiver_id"]),))
                st.caption("Eşleştiğin Kişinin Hediye Tercihleri:")
                st.dataframe(prefs_receiver, use_container_width=True, hide_index=True)

    with col_right:
        st.subheader("Bana Hediye Gelecek Eşleşme (Receiver Rolü)")
        rec_df = run_query("""
            SELECT 
                v.match_id,
                v.event_title,
                v.giver_initials,
                v.giver_gender,
                v.meeting_keyword,
                m.verification_code,
                v.is_completed
            FROM vw_AnonymousMatchChat v
            JOIN Matches m ON v.match_id = m.match_id
            WHERE m.receiver_id = ?
        """, (active_user_id,))

        if rec_df.empty:
            st.info("Bu kullanıcı için gelen eşleşme bulunmuyor.")
        else:
            for _, row in rec_df.iterrows():
                durum_txt = "Teslim Alındı ✅" if row["is_completed"] else "Kod Girişi Bekleniyor 🔑"
                st.markdown(f"""
                <div class="card-box">
                    <strong>Etkinlik:</strong> {row['event_title']}<br>
                    <strong>Gönderen (Anonim):</strong> {row['giver_initials']} ({row['giver_gender']})<br>
                    <strong>Buluşma Kod Adı:</strong> <span class="badge-code">{row['meeting_keyword']}</span><br>
                    <strong>Doğrulama Kodun:</strong> <code>{row['verification_code']}</code><br>
                    <strong>Durum:</strong> {durum_txt}
                </div>
                """, unsafe_allow_html=True)

        st.divider()
        st.subheader("Teslimat Doğrulama (Stored Procedure)")
        with st.form("verify_form"):
            m_id = st.number_input("Eşleşme ID (match_id)", min_value=1, value=4, step=1)
            v_code = st.text_input("Doğrulama Kodu", value="HDY-9520")
            submitted = st.form_submit_button("Kodu Doğrula ve Teslimatı Tamamla")
            if submitted:
                next_log = run_query("SELECT ISNULL(MAX(log_id), 0) + 1 AS next_id FROM Notification_Logs;").iloc[0]["next_id"]
                sp_res = run_query(
                    "EXEC sp_VerifyGiftExchange @match_id = ?, @input_code = ?, @new_log_id = ?;",
                    (int(m_id), v_code.strip(), int(next_log))
                )
                msg_out = sp_res.iloc[0]["sonuc"]
                if msg_out.startswith("BAŞARILI"):
                    st.success(msg_out)
                else:
                    st.warning(msg_out)

with tab2:
    st.subheader("Kategori Ağacından Hediye Tercihi Ekle / Güncelle")
    cat_df = run_query("""
        SELECT 
            c.category_id,
            ISNULL(gp.name + N' -> ', N'') + ISNULL(p.name + N' -> ', N'') + c.name AS tam_yol
        FROM Categories c
        LEFT JOIN Categories p ON c.parent_id = p.category_id
        LEFT JOIN Categories gp ON p.parent_id = gp.category_id
        ORDER BY tam_yol
    """)
    cat_map = {r["tam_yol"]: int(r["category_id"]) for _, r in cat_df.iterrows()}

    c1, c2 = st.columns([1.2, 1.8])
    with c1:
        with st.form("pref_form"):
            chosen_cat = st.selectbox("Kategori Seçimi", list(cat_map.keys()))
            prio = st.slider("Öncelik Puanı (1 = Düşük, 5 = Çok Yüksek)", 1, 5, 5)
            note = st.text_area("Hediye İpucu Notu", placeholder="Örn: Bilim kurgu romanları veya V60 filtre kahve ekipmanları olabilir.")
            save_pref = st.form_submit_button("Tercihi Kaydet")
            if save_pref:
                cid = cat_map[chosen_cat]
                exists_df = run_query(
                    "SELECT preference_id FROM User_Preferences WHERE user_id = ? AND category_id = ?;",
                    (active_user_id, cid)
                )
                if not exists_df.empty:
                    run_query(
                        "UPDATE User_Preferences SET priority_level = ?, custom_note = ? WHERE user_id = ? AND category_id = ?;",
                        (int(prio), note, active_user_id, cid)
                    )
                    st.success("Mevcut kategori tercihi güncellendi.")
                else:
                    next_pid = run_query("SELECT ISNULL(MAX(preference_id), 0) + 1 AS next_id FROM User_Preferences;").iloc[0]["next_id"]
                    run_query(
                        "INSERT INTO User_Preferences (preference_id, user_id, category_id, priority_level, custom_note) VALUES (?, ?, ?, ?, ?);",
                        (int(next_pid), active_user_id, cid, int(prio), note)
                    )
                    st.success("Yeni kategori tercihi veritabanına eklendi.")

    with c2:
        st.caption("Kayıtlı Tercihlerin")
        my_prefs = run_query("""
            SELECT 
                up.preference_id AS ID,
                ISNULL(p.name + N' -> ', N'') + c.name AS Kategori,
                up.priority_level AS Oncelik,
                up.custom_note AS Not_Aciklama
            FROM User_Preferences up
            JOIN Categories c ON up.category_id = c.category_id
            LEFT JOIN Categories p ON c.parent_id = p.category_id
            WHERE up.user_id = ?
            ORDER BY up.priority_level DESC
        """, (active_user_id,))
        st.dataframe(my_prefs, use_container_width=True, hide_index=True)

with tab3:
    st.subheader("Anonim Eşleşme Sohbeti")
    my_matches = run_query("""
        SELECT 
            v.match_id,
            v.meeting_keyword + N' (' + v.giver_initials + N' -> ' + v.receiver_initials + N')' AS etiket
        FROM vw_AnonymousMatchChat v
        JOIN Matches m ON v.match_id = m.match_id
        WHERE m.giver_id = ? OR m.receiver_id = ?
    """, (active_user_id, active_user_id))

    if my_matches.empty:
        st.info("Bu kullanıcının sohbet odası yok.")
    else:
        m_map = {r["etiket"]: int(r["match_id"]) for _, r in my_matches.iterrows()}
        sel_match_label = st.selectbox("Sohbet Odası Seç", list(m_map.keys()))
        sel_match_id = m_map[sel_match_label]

        msgs = run_query("""
            SELECT 
                LEFT(u.first_name, 1) + N'. ' + LEFT(u.last_name, 1) + N'.' AS Gonderen,
                msg.message_text AS Mesaj,
                msg.sent_at AS Tarih
            FROM Messages msg
            JOIN Users u ON msg.sender_id = u.user_id
            WHERE msg.match_id = ?
            ORDER BY msg.sent_at ASC
        """, (sel_match_id,))
        st.dataframe(msgs, use_container_width=True, hide_index=True)

        with st.form("chat_form"):
            new_msg = st.text_input("Anonim Mesaj Yaz", placeholder="Örn: Yarın 14:00'te kütüphane önünde buluşalım mı?")
            send_btn = st.form_submit_button("Mesaj Gönder")
            if send_btn and new_msg.strip():
                next_mid = run_query("SELECT ISNULL(MAX(message_id), 0) + 1 AS next_id FROM Messages;").iloc[0]["next_id"]
                run_query(
                    "INSERT INTO Messages (message_id, match_id, sender_id, message_text, sent_at, is_read) VALUES (?, ?, ?, ?, GETDATE(), 0);",
                    (int(next_mid), sel_match_id, active_user_id, new_msg.strip())
                )
                st.success("Mesaj gönderildi. Sayfayı yenileyerek görebilirsiniz.")

with tab4:
    st.subheader("İleri Seviye Analiz Sorguları (JOIN + Aggregate + GROUP BY + HAVING)")
    q_choice = st.selectbox("Çalıştırılacak Analiz Sorgusu", [
        "1. Şehir ve Etkinlik Bazında Katılım ve Teslimat Performansı",
        "2. En Çok Tercih Edilen Kategorilerin Öncelik Ortalaması",
        "3. Anonim Eşleşme Görünümü (vw_AnonymousMatchChat)"
    ])
    if q_choice.startswith("1."):
        df_rep = run_query("""
            SELECT u.city AS sehir, e.title AS etkinlik_adi,
                   COUNT(DISTINCT ep.user_id) AS toplam_katilimci,
                   SUM(CASE WHEN m.is_completed = 1 THEN 1 ELSE 0 END) AS tamamlanan_teslimat
            FROM Events e
            JOIN Event_Participants ep ON e.event_id = ep.event_id
            JOIN Users u ON ep.user_id = u.user_id
            LEFT JOIN Matches m ON e.event_id = m.event_id AND ep.user_id = m.giver_id
            GROUP BY u.city, e.title
            HAVING COUNT(DISTINCT ep.user_id) >= 2;
        """)
    elif q_choice.startswith("2."):
        df_rep = run_query("""
            SELECT c.name AS kategori_adi, COUNT(up.preference_id) AS secilme_sayisi,
                   AVG(CAST(up.priority_level AS FLOAT)) AS ortalama_oncelik,
                   MAX(up.priority_level) AS en_yuksek_oncelik
            FROM Categories c
            JOIN User_Preferences up ON c.category_id = up.category_id
            JOIN Users u ON up.user_id = u.user_id
            GROUP BY c.name
            HAVING COUNT(up.preference_id) >= 2;
        """)
    else:
        df_rep = run_query("SELECT * FROM vw_AnonymousMatchChat;")

    st.dataframe(df_rep, use_container_width=True, hide_index=True)
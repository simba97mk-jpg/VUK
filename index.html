[index.html](https://github.com/user-attachments/files/36884501/index.html.html)
<!DOCTYPE html>
<html lang="uk">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
    <meta name="theme-color" content="#000000">
    <title>ВУК — В УКРАЇНІ</title>
    <style>
        /* Базовий скид та темна OLED тема */
        *, *::before, *::after {
            box-sizing: border-box;
            margin: 0;
            padding: 0;
            -webkit-tap-highlight-color: transparent;
        }

        :root {
            --bg-oled: #000000;
            --bg-card: #0d0d0d;
            --bg-surface: #141414;
            --bg-elevated: #1c1c1e;
            --border: #262626;
            --text-main: #ffffff;
            --text-muted: #9ca3af;
            --text-dim: #6b7280;
            --ua-blue: #0057B7;
            --ua-yellow: #FFD700;
            --danger: #ef4444;
            --success: #22c55e;
            --radius-sm: 10px;
            --radius-md: 16px;
            --radius-lg: 24px;
        }

        html, body {
            width: 100%;
            height: 100%;
            background: #050507;
            color: var(--text-main);
            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Inter", Arial, sans-serif;
            overflow: hidden;
            user-select: none;
        }

        body {
            display: flex;
            justify-content: center;
        }

        button, input, textarea, select {
            font-family: inherit;
            color: inherit;
            border: none;
            background: none;
            outline: none;
        }

        button {
            cursor: pointer;
        }

        /* Оболонка мобільного додатку */
        .app-shell {
            position: relative;
            width: 100%;
            max-width: 480px;
            height: 100vh;
            height: 100dvh;
            background: var(--bg-oled);
            display: flex;
            flex-direction: column;
            border-left: 1px solid var(--border);
            border-right: 1px solid var(--border);
            overflow: hidden;
        }

        .hidden {
            display: none !important;
        }

        .no-scrollbar::-webkit-scrollbar {
            display: none;
        }
        .no-scrollbar {
            -ms-overflow-style: none;
            scrollbar-width: none;
        }

        /* Анімації */
        @keyframes fadeInOut {
            0% { opacity: 0; transform: translate(-50%, -10px); }
            15% { opacity: 1; transform: translate(-50%, 0); }
            85% { opacity: 1; transform: translate(-50%, 0); }
            100% { opacity: 0; transform: translate(-50%, -10px); }
        }
        .toast-anim {
            animation: fadeInOut 2.4s ease forwards;
        }

        @keyframes heartPop {
            0% { transform: scale(1); }
            30% { transform: scale(1.38); }
            60% { transform: scale(0.92); }
            100% { transform: scale(1); }
        }
        .animate-heart {
            animation: heartPop 0.35s ease;
        }

        @keyframes slideUp {
            from { transform: translateY(100%); opacity: 0.6; }
            to { transform: translateY(0); opacity: 1; }
        }
        .animate-slide-up {
            animation: slideUp 0.28s cubic-bezier(0.16, 1, 0.3, 1);
        }

        @keyframes eqBar {
            0%, 100% { height: 6px; }
            50% { height: 26px; }
        }
        .eq-bar {
            width: 6px;
            border-radius: 999px;
            background: var(--ua-yellow);
        }
        .eq-bar:nth-child(1) { animation: eqBar 0.8s infinite ease-in-out; background: var(--ua-blue); }
        .eq-bar:nth-child(2) { animation: eqBar 0.5s infinite ease-in-out 0.1s; background: #fff; }
        .eq-bar:nth-child(3) { animation: eqBar 0.9s infinite ease-in-out 0.2s; background: var(--ua-yellow); }
        .eq-bar:nth-child(4) { animation: eqBar 0.6s infinite ease-in-out 0.3s; background: #fff; }

        @keyframes spinSlow {
            from { transform: rotate(0deg); }
            to { transform: rotate(360deg); }
        }
        .animate-spin-slow {
            animation: spinSlow 7s linear infinite;
        }

        /* Пульсуюче кільце для активного спікера / дзвінка */
        @keyframes voicePulse {
            0% { box-shadow: 0 0 0 0 rgba(255, 215, 0, 0.75), 0 0 0 0 rgba(0, 87, 183, 0.65); }
            50% { box-shadow: 0 0 0 9px rgba(255, 215, 0, 0), 0 0 0 16px rgba(0, 87, 183, 0.15); }
            100% { box-shadow: 0 0 0 0 rgba(255, 215, 0, 0), 0 0 0 0 rgba(0, 87, 183, 0); }
        }
        .speaking-ring {
            animation: voicePulse 1.6s infinite ease-out;
            border-color: var(--ua-yellow) !important;
        }

        /* Анімація зльоту реакцій у голосовій кімнаті */
        @keyframes floatReaction {
            0% { transform: translateY(0) scale(0.8); opacity: 1; }
            60% { opacity: 1; }
            100% { transform: translateY(-230px) scale(1.45); opacity: 0; }
        }
        .floating-emoji {
            position: absolute;
            bottom: 100px;
            font-size: 30px;
            pointer-events: none;
            animation: floatReaction 2.2s cubic-bezier(0.22, 1, 0.36, 1) forwards;
            z-index: 80;
        }

        /* Живий індикатор "НАЖИВО" */
        @keyframes liveDot {
            0%, 100% { opacity: 1; transform: scale(1); }
            50% { opacity: 0.4; transform: scale(0.8); }
        }
        .live-dot {
            width: 8px;
            height: 8px;
            border-radius: 50%;
            background: var(--danger);
            display: inline-block;
            animation: liveDot 1.2s infinite ease-in-out;
        }

        /* Toast контейнер */
        #toast-container {
            position: fixed;
            top: 20px;
            left: 50%;
            transform: translateX(-50%);
            z-index: 200;
            pointer-events: none;
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 8px;
        }
        .toast {
            background: #ffffff;
            color: #000000;
            padding: 9px 18px;
            border-radius: 999px;
            font-size: 12px;
            font-weight: 700;
            box-shadow: 0 10px 28px rgba(0, 0, 0, 0.65);
        }

        /* Основні екрани */
        .view {
            flex: 1;
            overflow-y: auto;
            padding-bottom: 76px;
        }

        /* Шапка */
        .top-header {
            position: sticky;
            top: 0;
            z-index: 30;
            background: rgba(0, 0, 0, 0.92);
            backdrop-filter: blur(12px);
            border-bottom: 1px solid var(--border);
        }
        .header-row {
            padding: 12px 16px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 10px;
        }
        .brand {
            display: flex;
            align-items: center;
            gap: 10px;
        }
        .brand-logo {
            width: 34px;
            height: 34px;
            border-radius: 11px;
            background: linear-gradient(135deg, var(--ua-blue) 0%, #2563eb 50%, var(--ua-yellow) 100%);
            display: flex;
            align-items: center;
            justify-content: center;
            font-weight: 900;
            font-size: 16px;
            color: #fff;
            border: 1px solid rgba(255, 255, 255, 0.18);
            box-shadow: 0 4px 14px rgba(0, 87, 183, 0.35);
        }
        .brand-title {
            font-size: 18px;
            font-weight: 900;
            letter-spacing: -0.02em;
            background: linear-gradient(90deg, #3b82f6, #ffffff, var(--ua-yellow));
            -webkit-background-clip: text;
            background-clip: text;
            color: transparent;
            line-height: 1.05;
        }
        .brand-sub {
            font-size: 9px;
            font-weight: 700;
            letter-spacing: 0.18em;
            color: var(--text-muted);
            text-transform: uppercase;
        }
        .header-actions {
            display: flex;
            align-items: center;
            gap: 6px;
        }
        .icon-btn {
            position: relative;
            width: 38px;
            height: 38px;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            color: var(--text-muted);
            transition: background 0.15s, color 0.15s, transform 0.1s;
        }
        .icon-btn:hover {
            background: var(--bg-surface);
            color: #fff;
        }
        .icon-btn:active {
            transform: scale(0.92);
        }
        .badge {
            position: absolute;
            top: 3px;
            right: 3px;
            min-width: 16px;
            height: 16px;
            padding: 0 4px;
            border-radius: 999px;
            background: var(--ua-yellow);
            color: #000;
            font-size: 10px;
            font-weight: 900;
            display: flex;
            align-items: center;
            justify-content: center;
        }

        /* Чіпи міст */
        .city-bar {
            display: flex;
            align-items: center;
            gap: 8px;
            padding: 0 16px 12px;
            overflow-x: auto;
        }
        .city-chip {
            flex-shrink: 0;
            padding: 6px 14px;
            border-radius: 999px;
            font-size: 12px;
            font-weight: 600;
            background: var(--bg-card);
            border: 1px solid var(--border);
            color: var(--text-muted);
            transition: all 0.15s;
        }
        .city-chip.active {
            background: var(--ua-blue);
            border-color: var(--ua-blue);
            color: #fff;
            box-shadow: 0 3px 12px rgba(0, 87, 183, 0.4);
        }

        /* Картка поста */
        .post-card {
            padding: 16px;
            border-bottom: 1px solid var(--border);
            display: flex;
            gap: 12px;
        }
        .avatar {
            width: 42px;
            height: 42px;
            border-radius: 50%;
            object-fit: cover;
            border: 1px solid var(--border);
            background: var(--bg-surface);
            flex-shrink: 0;
            display: flex;
            align-items: center;
            justify-content: center;
            font-weight: 800;
            font-size: 15px;
            color: #fff;
        }
        .avatar-sm {
            width: 34px;
            height: 34px;
            font-size: 12px;
        }
        .avatar-lg {
            width: 68px;
            height: 68px;
            font-size: 24px;
            border: 2px solid var(--ua-yellow);
        }
        .post-body {
            flex: 1;
            min-width: 0;
        }
        .post-head {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 8px;
        }
        .post-author-wrap {
            display: flex;
            align-items: center;
            gap: 6px;
            min-width: 0;
        }
        .post-author {
            font-size: 14px;
            font-weight: 700;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }
        .post-handle {
            font-size: 12px;
            color: var(--text-dim);
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }
        .post-meta {
            display: flex;
            align-items: center;
            gap: 6px;
            flex-shrink: 0;
        }
        .city-pill {
            font-size: 10px;
            padding: 2px 8px;
            border-radius: 999px;
            background: var(--bg-surface);
            border: 1px solid var(--border);
            color: #d1d5db;
        }
        .post-time {
            font-size: 11px;
            color: var(--text-dim);
        }
        .post-text {
            font-size: 14px;
            line-height: 1.5;
            color: #e5e7eb;
            margin-top: 6px;
            white-space: pre-line;
            word-wrap: break-word;
        }
        .hashtag {
            color: var(--ua-yellow);
            font-weight: 500;
        }
        .post-image-wrap {
            margin-top: 10px;
            border-radius: var(--radius-md);
            overflow: hidden;
            border: 1px solid var(--border);
            background: var(--bg-card);
        }
        .post-image {
            width: 100%;
            max-height: 300px;
            object-fit: cover;
            display: block;
        }

        /* Опитування */
        .poll-box {
            margin-top: 12px;
            padding: 12px;
            border-radius: var(--radius-md);
            background: var(--bg-card);
            border: 1px solid var(--border);
            display: flex;
            flex-direction: column;
            gap: 8px;
        }
        .poll-opt {
            position: relative;
            width: 100%;
            padding: 10px 12px;
            border-radius: 11px;
            border: 1px solid var(--border);
            text-align: left;
            overflow: hidden;
            font-size: 13px;
        }
        .poll-opt.chosen {
            border-color: var(--ua-yellow);
        }
        .poll-fill {
            position: absolute;
            top: 0;
            bottom: 0;
            left: 0;
            background: rgba(255, 255, 255, 0.09);
            transition: width 0.45s ease;
        }
        .poll-opt.chosen .poll-fill {
            background: rgba(0, 87, 183, 0.45);
        }
        .poll-opt-content {
            position: relative;
            display: flex;
            justify-content: space-between;
            align-items: center;
            gap: 8px;
        }
        .poll-pct {
            color: var(--ua-yellow);
            font-weight: 700;
            font-size: 12px;
        }
        .poll-meta {
            font-size: 11px;
            color: var(--text-dim);
            padding-top: 2px;
        }

        /* Панель дій поста */
        .post-actions {
            display: flex;
            align-items: center;
            gap: 18px;
            margin-top: 12px;
            color: var(--text-muted);
        }
        .action-btn {
            display: flex;
            align-items: center;
            gap: 5px;
            font-size: 12px;
            color: var(--text-muted);
            padding: 4px 2px;
            transition: color 0.15s;
        }
        .action-btn:hover { color: #fff; }
        .action-btn.liked, .action-btn.saved { color: var(--ua-yellow); }
        .ml-auto { margin-left: auto; }

        /* TikTok вертикальна стрічка */
        #view-video {
            padding-bottom: 0;
            overflow: hidden;
            position: relative;
            background: #000;
        }
        .video-top-overlay {
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            z-index: 20;
            display: flex;
            justify-content: center;
            align-items: center;
            gap: 20px;
            padding: 16px 16px 12px;
            background: linear-gradient(to bottom, rgba(0,0,0,0.82), transparent);
            font-size: 14px;
            font-weight: 700;
        }
        .video-tab-active {
            color: #fff;
            border-bottom: 2px solid var(--ua-yellow);
            padding-bottom: 4px;
        }
        .snap-container {
            height: calc(100vh - 64px);
            height: calc(100dvh - 64px);
            overflow-y: scroll;
            scroll-snap-type: y mandatory;
        }
        .snap-item {
            position: relative;
            height: calc(100vh - 64px);
            height: calc(100dvh - 64px);
            scroll-snap-align: start;
            scroll-snap-stop: always;
            display: flex;
            flex-direction: column;
            justify-content: flex-end;
            padding: 20px;
            overflow: hidden;
        }
        .video-eq {
            position: absolute;
            inset: 0;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            opacity: 0.45;
            pointer-events: none;
        }
        .video-right-rail {
            position: absolute;
            right: 12px;
            bottom: 24px;
            z-index: 10;
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 18px;
        }
        .rail-btn {
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 4px;
            color: #fff;
            font-size: 12px;
            font-weight: 600;
        }
        .rail-btn.active { color: var(--ua-yellow); }
        .video-info {
            position: relative;
            z-index: 10;
            max-width: 76%;
            margin-bottom: 8px;
        }
        .track-pill {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            font-size: 12px;
            padding: 6px 12px;
            border-radius: 999px;
            background: rgba(0, 0, 0, 0.5);
            border: 1px solid rgba(255, 255, 255, 0.14);
            margin-top: 10px;
            max-width: 240px;
            overflow: hidden;
            white-space: nowrap;
            text-overflow: ellipsis;
        }
        .vinyl {
            width: 38px;
            height: 38px;
            border-radius: 50%;
            background: #111;
            border: 4px solid #333;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 12px;
            font-weight: 800;
            color: var(--ua-yellow);
        }

        /* Пошук */
        .page-pad {
            padding: 16px;
        }
        .page-title {
            font-size: 22px;
            font-weight: 800;
        }
        .input-box {
            width: 100%;
            background: var(--bg-card);
            border: 1px solid var(--border);
            border-radius: 14px;
            padding: 12px 14px;
            font-size: 14px;
            color: #fff;
        }
        .input-box:focus {
            border-color: var(--ua-blue);
        }
        .tag-list {
            display: flex;
            flex-wrap: wrap;
            gap: 8px;
            margin: 14px 0 20px;
        }
        .tag-btn {
            padding: 7px 14px;
            border-radius: 999px;
            background: var(--bg-card);
            border: 1px solid var(--border);
            font-size: 12px;
            font-weight: 600;
        }
        .tag-btn:hover {
            border-color: var(--ua-yellow);
        }

        /* Сповіщення */
        .notif-item {
            padding: 14px 16px;
            border-bottom: 1px solid var(--border);
            display: flex;
            align-items: flex-start;
            gap: 12px;
        }
        .notif-item.unread {
            background: rgba(255, 255, 255, 0.035);
        }
        .notif-icon {
            width: 36px;
            height: 36px;
            border-radius: 50%;
            background: var(--bg-surface);
            border: 1px solid var(--border);
            display: flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
        }
        .unread-dot {
            width: 8px;
            height: 8px;
            border-radius: 50%;
            background: var(--ua-yellow);
            margin-top: 8px;
            flex-shrink: 0;
        }

        /* Профіль */
        .profile-header {
            padding: 16px;
        }
        .profile-top {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;
            gap: 12px;
        }
        .profile-stats {
            display: flex;
            gap: 16px;
            font-size: 12px;
            color: var(--text-muted);
            margin-top: 14px;
        }
        .profile-stats strong {
            color: #fff;
        }
        .btn-row {
            display: flex;
            gap: 8px;
            margin-top: 16px;
        }
        .btn-secondary {
            flex: 1;
            padding: 10px 12px;
            border-radius: 12px;
            background: var(--bg-card);
            border: 1px solid var(--border);
            font-size: 13px;
            font-weight: 600;
            text-align: center;
        }
        .btn-primary {
            flex: 1;
            padding: 10px 12px;
            border-radius: 12px;
            background: linear-gradient(135deg, var(--ua-blue), #2563eb, var(--ua-yellow));
            font-size: 13px;
            font-weight: 700;
            color: #fff;
            text-align: center;
        }
        .tabs-row {
            display: flex;
            border-bottom: 1px solid var(--border);
        }
        .tab-btn {
            flex: 1;
            padding: 12px 6px;
            font-size: 12px;
            font-weight: 600;
            color: var(--text-dim);
            border-bottom: 2px solid transparent;
        }
        .tab-btn.active {
            color: #fff;
            border-bottom-color: var(--ua-yellow);
        }

        /* Повідомлення & Голосові кімнати */
        .seg-switch {
            display: flex;
            background: var(--bg-surface);
            border: 1px solid var(--border);
            border-radius: 12px;
            padding: 4px;
            margin: 12px 16px;
            gap: 4px;
        }
        .seg-btn {
            flex: 1;
            padding: 8px;
            border-radius: 9px;
            font-size: 13px;
            font-weight: 700;
            color: var(--text-muted);
            transition: all 0.15s;
        }
        .seg-btn.active {
            background: var(--ua-blue);
            color: #fff;
        }
        .chat-item {
            display: flex;
            align-items: center;
            gap: 12px;
            padding: 13px 16px;
            border-bottom: 1px solid var(--border);
            width: 100%;
            text-align: left;
        }
        .chat-item:hover {
            background: rgba(255, 255, 255, 0.03);
        }
        .avatar-wrap {
            position: relative;
            flex-shrink: 0;
        }
        .online-dot {
            position: absolute;
            right: 1px;
            bottom: 1px;
            width: 11px;
            height: 11px;
            border-radius: 50%;
            background: var(--success);
            border: 2px solid var(--bg-oled);
        }
        .chat-info {
            flex: 1;
            min-width: 0;
        }
        .chat-name-row {
            display: flex;
            justify-content: space-between;
            align-items: center;
            gap: 8px;
        }
        .chat-name {
            font-size: 14px;
            font-weight: 700;
        }
        .chat-time {
            font-size: 11px;
            color: var(--text-dim);
        }
        .chat-preview {
            font-size: 13px;
            color: var(--text-muted);
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
            margin-top: 3px;
        }
        .chat-unread {
            min-width: 20px;
            height: 20px;
            padding: 0 6px;
            border-radius: 999px;
            background: var(--ua-yellow);
            color: #000;
            font-size: 11px;
            font-weight: 800;
            display: flex;
            align-items: center;
            justify-content: center;
        }

        /* Картка голосової кімнати */
        .room-card {
            margin: 10px 16px;
            padding: 16px;
            border-radius: var(--radius-md);
            background: var(--bg-card);
            border: 1px solid var(--border);
        }
        .room-top {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 8px;
        }
        .live-badge {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            font-size: 10px;
            font-weight: 800;
            letter-spacing: 0.08em;
            color: #fff;
            background: rgba(239, 68, 68, 0.2);
            border: 1px solid rgba(239, 68, 68, 0.45);
            padding: 3px 8px;
            border-radius: 999px;
        }
        .room-title {
            font-size: 15px;
            font-weight: 800;
            margin-bottom: 6px;
        }
        .room-desc {
            font-size: 12px;
            color: var(--text-muted);
            margin-bottom: 12px;
        }
        .room-footer {
            display: flex;
            justify-content: space-between;
            align-items: center;
        }
        .room-avatars {
            display: flex;
            align-items: center;
        }
        .room-avatars .avatar {
            width: 28px;
            height: 28px;
            font-size: 10px;
            margin-left: -8px;
            border: 2px solid var(--bg-card);
        }
        .room-avatars .avatar:first-child {
            margin-left: 0;
        }
        .join-btn {
            padding: 8px 16px;
            border-radius: 999px;
            background: var(--ua-blue);
            color: #fff;
            font-size: 12px;
            font-weight: 700;
        }

        /* Плаваючий міні-бар голосової кімнати */
        .voice-mini-bar {
            position: fixed;
            bottom: 70px;
            left: 50%;
            transform: translateX(-50%);
            width: calc(100% - 20px);
            max-width: 460px;
            background: var(--bg-elevated);
            border: 1px solid var(--ua-blue);
            border-radius: 16px;
            padding: 10px 14px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 10px;
            z-index: 45;
            box-shadow: 0 8px 24px rgba(0, 0, 0, 0.7);
            cursor: pointer;
        }

        /* Нижня навігація */
        .bottom-nav {
            position: fixed;
            bottom: 0;
            left: 50%;
            transform: translateX(-50%);
            width: 100%;
            max-width: 480px;
            height: 64px;
            background: rgba(0, 0, 0, 0.96);
            backdrop-filter: blur(14px);
            border-top: 1px solid var(--border);
            display: flex;
            align-items: center;
            justify-content: space-around;
            z-index: 40;
            padding: 0 6px;
        }
        .nav-btn {
            position: relative;
            padding: 8px 12px;
            color: var(--text-dim);
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 2px;
            font-size: 10px;
            font-weight: 600;
        }
        .nav-btn.active {
            color: #fff;
        }
        .nav-create {
            width: 46px;
            height: 34px;
            border-radius: 11px;
            background: linear-gradient(135deg, var(--ua-blue), #2563eb, var(--ua-yellow));
            display: flex;
            align-items: center;
            justify-content: center;
            color: #fff;
            border: 1px solid rgba(255, 255, 255, 0.16);
        }

        /* Модальні вікна та шторки */
        .modal-backdrop {
            position: fixed;
            inset: 0;
            z-index: 60;
            background: rgba(0, 0, 0, 0.82);
            backdrop-filter: blur(6px);
            display: flex;
            align-items: flex-end;
            justify-content: center;
        }
        .modal-backdrop.center {
            align-items: center;
            padding: 16px;
        }
        .sheet {
            width: 100%;
            max-width: 480px;
            max-height: 90vh;
            overflow-y: auto;
            background: var(--bg-card);
            border-top: 1px solid var(--border);
            border-radius: 26px 26px 0 0;
            padding: 18px;
        }
        .dialog {
            width: 100%;
            max-width: 380px;
            background: var(--bg-card);
            border: 1px solid var(--border);
            border-radius: 24px;
            padding: 20px;
        }
        .sheet-head {
            display: flex;
            justify-content: space-between;
            align-items: center;
            padding-bottom: 12px;
            border-bottom: 1px solid var(--border);
            margin-bottom: 14px;
        }
        .sheet-title {
            font-size: 16px;
            font-weight: 800;
        }

        /* Повноекранний чат 1-на-1 */
        .fullscreen-overlay {
            position: fixed;
            inset: 0;
            z-index: 55;
            display: flex;
            justify-content: center;
            background: #000;
        }
        .fullscreen-shell {
            width: 100%;
            max-width: 480px;
            height: 100%;
            display: flex;
            flex-direction: column;
            background: var(--bg-oled);
            border-left: 1px solid var(--border);
            border-right: 1px solid var(--border);
            position: relative;
        }
        .chat-messages {
            flex: 1;
            overflow-y: auto;
            padding: 16px;
            display: flex;
            flex-direction: column;
            gap: 10px;
        }
        .bubble {
            max-width: 78%;
            padding: 10px 14px;
            border-radius: 18px;
            font-size: 14px;
            line-height: 1.4;
            word-wrap: break-word;
        }
        .bubble.me {
            align-self: flex-end;
            background: var(--ua-blue);
            color: #fff;
            border-bottom-right-radius: 5px;
        }
        .bubble.them {
            align-self: flex-start;
            background: var(--bg-elevated);
            color: #f3f4f6;
            border-bottom-left-radius: 5px;
        }
        .shared-post-card {
            margin-top: 6px;
            padding: 10px;
            border-radius: 12px;
            background: rgba(0, 0, 0, 0.35);
            border: 1px solid rgba(255, 255, 255, 0.14);
            cursor: pointer;
        }
        .chat-input-bar {
            padding: 10px 12px;
            border-top: 1px solid var(--border);
            background: var(--bg-oled);
            display: flex;
            gap: 8px;
            align-items: center;
        }
        .send-btn {
            width: 40px;
            height: 40px;
            border-radius: 50%;
            background: linear-gradient(135deg, var(--ua-blue), var(--ua-yellow));
            color: #000;
            display: flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
        }

        /* Повноекранна голосова кімната / дзвінок */
        .voice-stage {
            flex: 1;
            overflow-y: auto;
            padding: 20px 16px;
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 18px 10px;
            align-content: start;
        }
        .speaker-tile {
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 8px;
            text-align: center;
        }
        .speaker-avatar {
            width: 68px;
            height: 68px;
            border-radius: 50%;
            border: 2px solid var(--border);
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 22px;
            font-weight: 800;
            color: #fff;
            position: relative;
        }
        .speaker-name {
            font-size: 12px;
            font-weight: 600;
            max-width: 100%;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }
        .speaker-role {
            font-size: 10px;
            color: var(--text-dim);
        }
        .voice-controls {
            padding: 16px;
            border-top: 1px solid var(--border);
            background: var(--bg-card);
            display: flex;
            flex-direction: column;
            gap: 14px;
        }
        .reaction-row {
            display: flex;
            justify-content: space-around;
        }
        .reaction-btn {
            font-size: 22px;
            padding: 6px 10px;
            border-radius: 12px;
            background: var(--bg-surface);
            border: 1px solid var(--border);
        }
        .ctrl-row {
            display: flex;
            justify-content: space-around;
            align-items: center;
        }
        .ctrl-btn {
            width: 52px;
            height: 52px;
            border-radius: 50%;
            background: var(--bg-elevated);
            border: 1px solid var(--border);
            color: #fff;
            display: flex;
            align-items: center;
            justify-content: center;
        }
        .ctrl-btn.active {
            background: var(--ua-blue);
            border-color: var(--ua-yellow);
        }
        .ctrl-btn.danger {
            background: var(--danger);
            border-color: var(--danger);
        }
        .ctrl-label {
            font-size: 10px;
            color: var(--text-muted);
            margin-top: 4px;
            text-align: center;
        }

        /* Сітка друзів у шторці Поділитися */
        .friends-strip {
            display: flex;
            gap: 12px;
            overflow-x: auto;
            padding: 12px 0;
        }
        .friend-share-item {
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 6px;
            min-width: 68px;
            font-size: 11px;
        }
        .share-row {
            display: grid;
            grid-template-columns: repeat(4, 1fr);
            gap: 10px;
            margin-top: 14px;
            padding-top: 14px;
            border-top: 1px solid var(--border);
        }
        .share-action {
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 6px;
            font-size: 11px;
            color: var(--text-muted);
        }
        .share-circle {
            width: 46px;
            height: 46px;
            border-radius: 50%;
            background: var(--bg-surface);
            border: 1px solid var(--border);
            display: flex;
            align-items: center;
            justify-content: center;
            color: #fff;
        }
        .city-list-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 8px;
            margin-top: 12px;
            max-height: 55vh;
            overflow-y: auto;
        }
        .city-list-btn {
            padding: 11px 12px;
            border-radius: 12px;
            background: var(--bg-surface);
            border: 1px solid var(--border);
            font-size: 13px;
            font-weight: 600;
            text-align: left;
        }
        .city-list-btn.active {
            border-color: var(--ua-yellow);
            background: rgba(0, 87, 183, 0.3);
        }
        .empty-state {
            padding: 40px 20px;
            text-align: center;
            color: var(--text-dim);
            font-size: 13px;
        }
        .field-label {
            display: block;
            font-size: 11px;
            font-weight: 600;
            color: var(--text-muted);
            margin: 10px 0 5px;
        }
    </style>
</head>
<body>
    <div id="toast-container"></div>

    <div class="app-shell">
        <!-- 1. ГОЛОВНА (THREADS) -->
        <main id="view-home" class="view no-scrollbar">
            <header class="top-header">
                <div class="header-row">
                    <div class="brand">
                        <div class="brand-logo">В</div>
                        <div>
                            <div class="brand-title">ВУК</div>
                            <div class="brand-sub">В УКРАЇНІ</div>
                        </div>
                    </div>
                    <div class="header-actions">
                        <button class="icon-btn" onclick="openCityModal()" aria-label="Вибрати місто">
                            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/></svg>
                        </button>
                        <button class="icon-btn" onclick="switchTab('messages')" aria-label="Повідомлення">
                            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>
                            <span id="msg-badge" class="badge hidden">0</span>
                        </button>
                    </div>
                </div>
                <div id="city-chips" class="city-bar no-scrollbar"></div>
            </header>
            <div id="threads-feed"></div>
        </main>

        <!-- 2. ВІДЕО (TIKTOK) -->
        <main id="view-video" class="view hidden">
            <div class="video-top-overlay">
                <span id="video-city-label" style="color: rgba(255,255,255,0.65); cursor: pointer;" onclick="openCityModal()">Вся Україна</span>
                <span class="video-tab-active">ВУК Відео</span>
            </div>
            <div id="tiktok-feed" class="snap-container no-scrollbar"></div>
        </main>

        <!-- 3. ПОШУК -->
        <main id="view-search" class="view hidden no-scrollbar page-pad">
            <div style="display:flex; justify-content:space-between; align-items:baseline; margin-bottom:14px;">
                <h2 class="page-title">Пошук</h2>
                <span style="font-size:11px; color:var(--text-dim); font-weight:700;">ВУК • В УКРАЇНІ</span>
            </div>
            <input id="search-input" type="text" class="input-box" placeholder="Шукати пости, міста, #теги або авторів...">
            <div class="tag-list">
                <button class="tag-btn" onclick="setSearch('#харків')">#харків</button>
                <button class="tag-btn" onclick="setSearch('#київ')">#київ</button>
                <button class="tag-btn" onclick="setSearch('#львів')">#львів</button>
                <button class="tag-btn" onclick="setSearch('#одеса')">#одеса</button>
                <button class="tag-btn" onclick="setSearch('#музика')">#музика</button>
                <button class="tag-btn" onclick="setSearch('#fpv')">#fpv</button>
                <button class="tag-btn" onclick="setSearch('#айті')">#айті</button>
            </div>
            <div id="search-results"></div>
        </main>

        <!-- 4. СПОВІЩЕННЯ -->
        <main id="view-notifications" class="view hidden no-scrollbar">
            <header class="top-header">
                <div class="header-row">
                    <h2 class="page-title" style="font-size:20px;">Сповіщення</h2>
                    <button onclick="markAllNotificationsRead()" style="font-size:12px; font-weight:700; color:var(--ua-yellow);">Прочитати всі</button>
                </div>
            </header>
            <div id="notifications-list"></div>
        </main>

        <!-- 5. ПОВІДОМЛЕННЯ & ГОЛОСОВІ ЧАТИ -->
        <main id="view-messages" class="view hidden no-scrollbar">
            <header class="top-header">
                <div class="header-row">
                    <h2 class="page-title" style="font-size:20px;">Повідомлення</h2>
                    <button onclick="openCreateRoomModal()" style="font-size:12px; font-weight:700; padding:6px 12px; border-radius:999px; background:var(--bg-surface); border:1px solid var(--border); color:var(--ua-yellow);">
                        + Кімната
                    </button>
                </div>
                <div class="seg-switch">
                    <button id="seg-chats" class="seg-btn active" onclick="setMsgSegment('chats')">Чати</button>
                    <button id="seg-voice" class="seg-btn" onclick="setMsgSegment('voice')">Голосові</button>
                </div>
            </header>

            <div id="msg-chats-panel">
                <div style="padding: 4px 16px 10px;">
                    <input id="dm-search" type="text" class="input-box" placeholder="Пошук друга або переписки...">
                </div>
                <div id="dm-list"></div>
            </div>

            <div id="msg-voice-panel" class="hidden">
                <div style="padding: 4px 16px 8px;">
                    <button class="btn-primary" style="width:100%;" onclick="openCreateRoomModal()">+ Створити голосову кімнату</button>
                </div>
                <div id="voice-rooms-list"></div>
            </div>
        </main>

        <!-- 6. ПРОФІЛЬ -->
        <main id="view-profile" class="view hidden no-scrollbar">
            <header class="top-header">
                <div class="header-row">
                    <span id="profile-city-top" style="font-size:12px; font-weight:700; color:var(--ua-yellow);">Харків</span>
                    <button class="icon-btn" onclick="openEditProfileModal()" aria-label="Налаштування">
                        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.69.28 1.15.96 1.15 1.72v.56c0 .76-.46 1.44-1.15 1.72z"/></svg>
                    </button>
                </div>
            </header>
            <div class="profile-header">
                <div class="profile-top">
                    <div>
                        <h2 id="profile-name" style="font-size:22px; font-weight:800;">Користувач ВУК</h2>
                        <div style="display:flex; align-items:center; gap:8px; margin-top:4px;">
                            <span id="profile-handle" style="font-size:13px; color:var(--text-muted);">@user_vuk</span>
                            <span class="city-pill" style="color:var(--ua-yellow); border-color:rgba(0,87,183,0.6);">В УКРАЇНІ</span>
                        </div>
                    </div>
                    <div id="profile-avatar" class="avatar avatar-lg" style="background: linear-gradient(135deg, var(--ua-blue), var(--ua-yellow));">К</div>
                </div>
                <p id="profile-bio" style="font-size:13px; line-height:1.5; color:#e5e7eb; margin-top:14px;"></p>
                <div class="profile-stats">
                    <span><strong id="profile-followers">142</strong> підписників</span>
                    <span><strong id="profile-posts-count">0</strong> публікацій</span>
                    <span><strong id="profile-saved-count">0</strong> збережено</span>
                </div>
                <div class="btn-row">
                    <button class="btn-secondary" onclick="openEditProfileModal()">Редагувати профіль</button>
                    <button class="btn-secondary" onclick="openShareSheet(null)">Поділитися</button>
                </div>
            </div>
            <div class="tabs-row">
                <button id="ptab-my" class="tab-btn active" onclick="setProfileTab('my')">Мої пости</button>
                <button id="ptab-saved" class="tab-btn" onclick="setProfileTab('saved')">Збережені</button>
                <button id="ptab-liked" class="tab-btn" onclick="setProfileTab('liked')">Лайкнуті</button>
            </div>
            <div id="profile-posts"></div>
        </main>

        <!-- МІНІ-БАР ГОЛОСОВОЇ КІМНАТИ -->
        <div id="voice-mini-bar" class="voice-mini-bar hidden" onclick="restoreVoiceRoom()">
            <div style="display:flex; align-items:center; gap:10px; min-width:0;">
                <span class="live-dot"></span>
                <div style="min-width:0;">
                    <div id="mini-room-title" style="font-size:13px; font-weight:700; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">Голосова кімната</div>
                    <div style="font-size:11px; color:var(--text-muted);">НАЖИВО • Натисніть, щоб розгорнути</div>
                </div>
            </div>
            <button onclick="event.stopPropagation(); leaveVoiceRoom();" style="padding:6px 12px; border-radius:999px; background:var(--danger); color:#fff; font-size:11px; font-weight:700;">Вийти</button>
        </div>

        <!-- НИЖНЯ НАВІГАЦІЯ -->
        <nav class="bottom-nav">
            <button id="nav-home" class="nav-btn active" onclick="switchTab('home')" aria-label="Головна">
                <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 9.5L12 3l9 6.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/></svg>
                <span>Головна</span>
            </button>
            <button id="nav-video" class="nav-btn" onclick="switchTab('video')" aria-label="Відео">
                <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="2" y="4" width="20" height="16" rx="3"/><polygon points="10 9 15 12 10 15 10 9" fill="currentColor"/></svg>
                <span>Відео</span>
            </button>
            <button class="nav-btn" onclick="openCreateModal()" aria-label="Створити">
                <div class="nav-create">
                    <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>
                </div>
            </button>
            <button id="nav-notifications" class="nav-btn" onclick="switchTab('notifications')" aria-label="Сповіщення">
                <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>
                <span id="notif-badge" class="badge hidden">0</span>
                <span>Події</span>
            </button>
            <button id="nav-profile" class="nav-btn" onclick="switchTab('profile')" aria-label="Профіль">
                <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>
                <span>Профіль</span>
            </button>
        </nav>
    </div>

    <!-- МОДАЛКА: ВИБІР МІСТА -->
    <div id="modal-city" class="modal-backdrop hidden" onclick="if(event.target===this) closeCityModal()">
        <div class="sheet animate-slide-up">
            <div class="sheet-head">
                <span class="sheet-title">Оберіть місто</span>
                <button onclick="closeCityModal()" style="color:var(--text-muted); font-size:20px;">&times;</button>
            </div>
            <input id="city-search-input" type="text" class="input-box" placeholder="Пошук міста України...">
            <div id="city-modal-grid" class="city-list-grid no-scrollbar"></div>
        </div>
    </div>

    <!-- МОДАЛКА: СТВОРЕННЯ ПОСТА -->
    <div id="modal-create" class="modal-backdrop hidden" onclick="if(event.target===this) closeCreateModal()">
        <div class="sheet animate-slide-up">
            <div class="sheet-head">
                <button onclick="closeCreateModal()" style="color:var(--text-muted); font-size:14px;">Скасувати</button>
                <span class="sheet-title">Новий пост у ВУК</span>
                <button onclick="publishPost()" style="color:var(--ua-yellow); font-weight:800; font-size:14px;">Опублікувати</button>
            </div>
            <div class="btn-row" style="margin-top:0; margin-bottom:12px;">
                <button id="fmt-thread" class="btn-primary" onclick="setCreateFormat('thread')">Текстовий пост</button>
                <button id="fmt-video" class="btn-secondary" onclick="setCreateFormat('video')">Вертикальне відео</button>
            </div>
            <label class="field-label">Місто</label>
            <select id="create-city" class="input-box"></select>

            <label class="field-label">Текст публікації</label>
            <textarea id="create-text" rows="4" class="input-box" style="resize:none;" placeholder="Що нового в Україні? Додай #хештег..."></textarea>

            <div id="create-photo-preview-wrap" class="hidden" style="position:relative; margin-top:10px; border-radius:14px; overflow:hidden; border:1px solid var(--border);">
                <img id="create-photo-preview" src="" alt="Прев'ю" style="width:100%; max-height:180px; object-fit:cover; display:block;">
                <button onclick="clearUploadedPhoto()" style="position:absolute; top:8px; right:8px; width:28px; height:28px; border-radius:50%; background:rgba(0,0,0,0.75); color:#fff;">&times;</button>
            </div>

            <div style="display:flex; gap:8px; margin-top:10px;">
                <label class="btn-secondary" style="flex:0 0 auto; cursor:pointer;">
                    Фото з галереї
                    <input id="create-file-input" type="file" accept="image/*" class="hidden" onchange="handleImageUpload(event)">
                </label>
                <input id="create-image-url" type="url" class="input-box" placeholder="або URL зображення...">
            </div>

            <div id="video-track-wrap" class="hidden">
                <label class="field-label">Назва треку</label>
                <input id="create-track" type="text" class="input-box" placeholder="Наприклад: Океан Ельзи — Обійми">
            </div>

            <div id="poll-toggle-wrap" style="margin-top:12px;">
                <button class="btn-secondary" style="width:100%; color:var(--ua-yellow);" onclick="togglePollBuilder()">+ Додати опитування</button>
                <div id="poll-builder" class="hidden" style="margin-top:10px; display:flex; flex-direction:column; gap:8px;">
                    <input type="text" class="input-box poll-opt-input" placeholder="Варіант 1">
                    <input type="text" class="input-box poll-opt-input" placeholder="Варіант 2">
                    <input type="text" class="input-box poll-opt-input" placeholder="Варіант 3 (необов'язково)">
                    <input type="text" class="input-box poll-opt-input" placeholder="Варіант 4 (необов'язково)">
                </div>
            </div>
        </div>
    </div>

    <!-- МОДАЛКА: КОМЕНТАРІ -->
    <div id="modal-comments" class="modal-backdrop hidden" onclick="if(event.target===this) closeCommentsModal()">
        <div class="sheet animate-slide-up" style="height:76vh; display:flex; flex-direction:column; padding:0;">
            <div class="sheet-head" style="padding:16px 18px; margin:0;">
                <span class="sheet-title">Коментарі</span>
                <button onclick="closeCommentsModal()" style="color:var(--text-muted); font-size:20px;">&times;</button>
            </div>
            <div id="comments-list" class="no-scrollbar" style="flex:1; overflow-y:auto; padding:16px;"></div>
            <div id="replying-banner" class="hidden" style="padding:8px 16px; background:var(--bg-surface); border-top:1px solid var(--border); display:flex; justify-content:space-between; font-size:12px;">
                <span>Відповідь для <strong id="replying-target" style="color:var(--ua-yellow);"></strong></span>
                <button onclick="cancelReply()" style="color:var(--text-muted);">Скасувати</button>
            </div>
            <div class="chat-input-bar">
                <input id="comment-input" type="text" class="input-box" style="border-radius:999px;" placeholder="Напиши коментар...">
                <button class="send-btn" onclick="submitComment()" aria-label="Надіслати">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="22" y1="2" x2="11" y2="13"/><polygon points="22 2 15 22 11 13 2 9 22 2"/></svg>
                </button>
            </div>
        </div>
    </div>

    <!-- МОДАЛКА: ПОДІЛИТИСЯ -->
    <div id="modal-share" class="modal-backdrop hidden" onclick="if(event.target===this) closeShareSheet()">
        <div class="sheet animate-slide-up">
            <div class="sheet-head">
                <span class="sheet-title">Поділитися з друзями</span>
                <button onclick="closeShareSheet()" style="color:var(--text-muted); font-size:20px;">&times;</button>
            </div>
            <input id="share-search" type="text" class="input-box" placeholder="Пошук друга...">
            <div id="share-friends-strip" class="friends-strip no-scrollbar"></div>
            <div class="share-row">
                <button class="share-action" onclick="shareExternal('telegram')">
                    <div class="share-circle" style="background:#229ED9; border-color:#229ED9;">TG</div>
                    <span>Telegram</span>
                </button>
                <button class="share-action" onclick="shareExternal('viber')">
                    <div class="share-circle" style="background:#7360f2; border-color:#7360f2;">VB</div>
                    <span>Viber</span>
                </button>
                <button class="share-action" onclick="shareExternal('native')">
                    <div class="share-circle">...</div>
                    <span>Інше</span>
                </button>
                <button class="share-action" onclick="copyShareLink()">
                    <div class="share-circle">URL</div>
                    <span>Копіювати</span>
                </button>
            </div>
        </div>
    </div>

    <!-- МОДАЛКА: РЕДАГУВАННЯ ПРОФІЛЮ -->
    <div id="modal-edit-profile" class="modal-backdrop center hidden" onclick="if(event.target===this) closeEditProfileModal()">
        <div class="dialog">
            <h3 class="sheet-title" style="margin-bottom:10px;">Редагувати профіль ВУК</h3>
            <label class="field-label">Ім'я</label>
            <input id="edit-name" type="text" class="input-box">
            <label class="field-label">Нікнейм</label>
            <input id="edit-handle" type="text" class="input-box">
            <label class="field-label">Місто</label>
            <select id="edit-city" class="input-box"></select>
            <label class="field-label">Про себе</label>
            <textarea id="edit-bio" rows="3" class="input-box" style="resize:none;"></textarea>
            <div class="btn-row">
                <button class="btn-secondary" onclick="closeEditProfileModal()">Скасувати</button>
                <button class="btn-primary" onclick="saveProfile()">Зберегти</button>
            </div>
        </div>
    </div>

    <!-- МОДАЛКА: СТВОРИТИ ГОЛОСОВУ КІМНАТУ -->
    <div id="modal-create-room" class="modal-backdrop center hidden" onclick="if(event.target===this) closeCreateRoomModal()">
        <div class="dialog">
            <h3 class="sheet-title" style="margin-bottom:10px;">Нова голосова кімната</h3>
            <label class="field-label">Назва кімнати</label>
            <input id="room-title-input" type="text" class="input-box" placeholder="Наприклад: Вечірній Харків">
            <label class="field-label">Опис / тема</label>
            <input id="room-desc-input" type="text" class="input-box" placeholder="Про що говоримо?">
            <label class="field-label">Місто</label>
            <select id="room-city-select" class="input-box"></select>
            <div class="btn-row">
                <button class="btn-secondary" onclick="closeCreateRoomModal()">Скасувати</button>
                <button class="btn-primary" onclick="createVoiceRoom()">Запустити</button>
            </div>
        </div>
    </div>

    <!-- ПОВНОЕКРАННИЙ ЧАТ 1-НА-1 -->
    <div id="chat-overlay" class="fullscreen-overlay hidden">
        <div class="fullscreen-shell">
            <header class="top-header">
                <div class="header-row">
                    <div style="display:flex; align-items:center; gap:10px;">
                        <button class="icon-btn" onclick="closeChat()" aria-label="Назад">
                            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2"><polyline points="15 18 9 12 15 6"/></svg>
                        </button>
                        <div id="chat-header-avatar" class="avatar avatar-sm"></div>
                        <div>
                            <div id="chat-header-name" style="font-size:15px; font-weight:700;">Друг</div>
                            <div id="chat-header-status" style="font-size:11px; color:var(--success);">в мережі</div>
                        </div>
                    </div>
                    <button class="icon-btn" onclick="startDirectCall()" style="color:var(--ua-yellow);" aria-label="Голосовий дзвінок">
                        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.12.86.3 1.7.57 2.5a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.58-1.14a2 2 0 0 1 2.11-.45c.8.27 1.64.45 2.5.57A2 2 0 0 1 22 16.92z"/></svg>
                    </button>
                </div>
            </header>
            <div id="chat-messages" class="chat-messages no-scrollbar"></div>
            <div class="chat-input-bar">
                <input id="chat-input" type="text" class="input-box" style="border-radius:999px;" placeholder="Написати повідомлення...">
                <button class="send-btn" onclick="sendChatMessage()" aria-label="Надіслати">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="22" y1="2" x2="11" y2="13"/><polygon points="22 2 15 22 11 13 2 9 22 2"/></svg>
                </button>
            </div>
        </div>
    </div>

    <!-- ПОВНОЕКРАННА ГОЛОСОВА КІМНАТА -->
    <div id="voice-room-overlay" class="fullscreen-overlay hidden">
        <div class="fullscreen-shell">
            <header class="top-header">
                <div class="header-row">
                    <button class="icon-btn" onclick="minimizeVoiceRoom()" aria-label="Згорнути">
                        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2"><polyline points="6 9 12 15 18 9"/></svg>
                    </button>
                    <div style="text-align:center; flex:1; min-width:0;">
                        <div id="vr-title" style="font-size:15px; font-weight:800; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">Голосова кімната</div>
                        <div style="font-size:11px; color:var(--ua-yellow); display:flex; align-items:center; justify-content:center; gap:6px;">
                            <span class="live-dot"></span>
                            <span id="vr-meta">НАЖИВО</span>
                        </div>
                    </div>
                    <button onclick="leaveVoiceRoom()" style="font-size:12px; font-weight:700; color:var(--danger); padding:6px 8px;">Вийти</button>
                </div>
            </header>

            <div id="voice-stage" class="voice-stage no-scrollbar"></div>

            <div class="voice-controls">
                <div class="reaction-row">
                    <button class="reaction-btn" onclick="sendReaction('🔥')">🔥</button>
                    <button class="reaction-btn" onclick="sendReaction('❤️')">❤️</button>
                    <button class="reaction-btn" onclick="sendReaction('🇺🇦')">🇺🇦</button>
                    <button class="reaction-btn" onclick="sendReaction('👏')">👏</button>
                    <button class="reaction-btn" onclick="sendReaction('😂')">😂</button>
                </div>
                <div class="ctrl-row">
                    <div>
                        <button id="vr-mic-btn" class="ctrl-btn" onclick="toggleVoiceMic()">
                            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 1a3 3 0 0 0-3 3v8a3 3 0 0 0 6 0V4a3 3 0 0 0-3-3z"/><path d="M19 10v2a7 7 0 0 1-14 0v-2"/><line x1="12" y1="19" x2="12" y2="23"/><line x1="8" y1="23" x2="16" y2="23"/></svg>
                        </button>
                        <div id="vr-mic-label" class="ctrl-label">Вимкнено</div>
                    </div>
                    <div>
                        <button id="vr-hand-btn" class="ctrl-btn" onclick="toggleRaiseHand()">
                            <span style="font-size:22px;">✋</span>
                        </button>
                        <div class="ctrl-label">Рука</div>
                    </div>
                    <div>
                        <button class="ctrl-btn danger" onclick="leaveVoiceRoom()">
                            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2"><path d="M10.68 13.31a16 16 0 0 0 3.41 2.6l1.27-1.27a2 2 0 0 1 2.11-.45c.91.34 1.85.57 2.81.7A2 2 0 0 1 22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.42 19.42 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.13.96.36 1.9.7 2.81a2 2 0 0 1-.45 2.11L8.09 9.91"/></svg>
                        </button>
                        <div class="ctrl-label">Вийти</div>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <script>
        /* ================================
           1. ДАНІ ТА БЕЗПЕЧНЕ СХОВИЩЕ
        ================================ */
        const CITIES = [
            'Вся Україна', 'Київ', 'Харків', 'Львів', 'Одеса', 'Дніпро', 'Запоріжжя',
            'Вінниця', 'Полтава', 'Чернігів', 'Черкаси', 'Житомир', 'Суми', 'Хмельницький',
            'Чернівці', 'Рівне', 'Івано-Франківськ', 'Тернопіль', 'Луцьк', 'Ужгород',
            'Миколаїв', 'Херсон', 'Кропивницький', 'Донецьк', 'Луганськ', 'Сімферополь', 'Севастополь'
        ];

        const STORAGE_KEY = 'vuk_app_state_v3';

        function safeLoad() {
            try {
                const raw = localStorage.getItem(STORAGE_KEY);
                return raw ? JSON.parse(raw) : null;
            } catch (e) {
                return null;
            }
        }

        function safeSave() {
            try {
                localStorage.setItem(STORAGE_KEY, JSON.stringify({
                    user, posts, notifications, conversations, voiceRooms
                }));
            } catch (e) {
                // Ігноруємо помилки квоти або обмеженого режиму браузера
            }
        }

        const DEFAULT_USER = {
            name: 'Користувач ВУК',
            handle: '@user_vuk',
            city: 'Харків',
            bio: 'У мережі ВУК (В УКРАЇНІ) 🇺🇦 Ділюся думками, треками та моментами дня.',
            followers: 142
        };

        const DEFAULT_FRIENDS = [
            { id: 'f1', name: 'Олена К.', handle: '@olena_kh', city: 'Харків', online: true, color: '#0057B7' },
            { id: 'f2', name: 'Максим ІТ', handle: '@max_dev', city: 'Київ', online: true, color: '#2563eb' },
            { id: 'f3', name: 'Іра Львів', handle: '@ira_lviv', city: 'Львів', online: false, color: '#9333ea' },
            { id: 'f4', name: 'Софія ОД', handle: '@sofia_od', city: 'Одеса', online: true, color: '#0891b2' },
            { id: 'f5', name: 'Тарас ДН', handle: '@taras_dn', city: 'Дніпро', online: false, color: '#ca8a04' }
        ];

        const DEFAULT_POSTS = [
            {
                id: 'p1', type: 'thread', city: 'Харків', author: 'Олена К.', handle: '@olena_kh', color: '#0057B7',
                time: '3 хв', text: 'Сьогодні в Харкові неймовірна атмосфера! Місто живе, працює і надихає. Хто ще з нами у ВУК? 💛💙 #харків #україна',
                image: '', likes: 245, liked: false, saved: false, reposts: 32,
                comments: [
                    { id: 'c1', author: 'Максим ІТ', handle: '@max_dev', text: 'Харків — незламний! Привіт з Подолу в Києві 🤝', parentId: null },
                    { id: 'c2', author: 'Олена К.', handle: '@olena_kh', text: '@max_dev Обіймаємо Київ 🇺🇦', parentId: 'c1' }
                ]
            },
            {
                id: 'p2', type: 'thread', city: 'Вся Україна', author: 'ВУК Опитування', handle: '@vuk_ua', color: '#1d4ed8',
                time: '15 хв', text: 'Яку функцію у ВУК чекаєте найбільше? Голосуйте нижче 👇 #україна #айті',
                image: '', likes: 189, liked: false, saved: true, reposts: 19,
                poll: {
                    votedIndex: null,
                    options: [
                        { text: 'Голосові кімнати по містах', votes: 112 },
                        { text: 'Стрімінг локальної музики', votes: 84 },
                        { text: 'Мапа подій поруч', votes: 67 },
                        { text: 'Групові канали районів', votes: 43 }
                    ]
                },
                comments: []
            },
            {
                id: 'p3', type: 'thread', city: 'Київ', author: 'Максим ІТ', handle: '@max_dev', color: '#2563eb',
                time: '40 хв', text: 'Тестуємо нову прошивку для польотних контролерів. Українські інженери реально створюють майбутнє! #fpv #айті #київ',
                image: '', likes: 412, liked: false, saved: false, reposts: 89, comments: []
            },
            {
                id: 'v1', type: 'video', city: 'Київ', author: 'Київ Вайб', handle: '@kyiv_vibe', color: '#0057B7',
                text: 'Нічний Київ та вечірні вогні — найкращий фон для нових ідей. Пишіть, з якого ви міста! ✨ #київ #музика',
                track: 'Океан Ельзи — Обійми (Lo-Fi Edit)',
                gradient: 'linear-gradient(135deg, #003a8c 0%, #09090b 55%, #665200 100%)',
                likes: 1840, liked: false, saved: false, comments: []
            },
            {
                id: 'v2', type: 'video', city: 'Львів', author: 'Львівська Хвиля', handle: '@lviv_music', color: '#9333ea',
                text: 'Коли ввімкнув улюблений український інді-плейлист і пишеш код під шум дощу у Львові 🎧 #львів #музика #айті',
                track: 'Скрябін — Люди як кораблі (Acoustic)',
                gradient: 'linear-gradient(135deg, #0057B7 0%, #1e1b4b 50%, #3b0764 100%)',
                likes: 963, liked: false, saved: false, comments: []
            }
        ];

        const DEFAULT_NOTIFICATIONS = [
            { id: 'n1', user: 'Олена К.', text: 'вподобала вашу публікацію у ВУК', time: '2 хв', read: false },
            { id: 'n2', user: 'Максим ІТ', text: 'відповів у гілці коментарів', time: '14 хв', read: false },
            { id: 'n3', user: 'Київ Вайб', text: 'проголосував в опитуванні', time: '32 хв', read: true }
        ];

        const DEFAULT_CONVERSATIONS = {
            f1: { unread: 1, messages: [{ from: 'them', text: 'Привіт! Як тобі оновлений ВУК?', time: '17:20' }] },
            f2: { unread: 0, messages: [{ from: 'me', text: 'Зайдеш у голосову кімнату по FPV?', time: '16:50' }, { from: 'them', text: 'Так, за 5 хвилин буду!', time: '16:52' }] },
            f3: { unread: 0, messages: [{ from: 'them', text: 'У Львові зараз класна погода ☕', time: '15:10' }] },
            f4: { unread: 0, messages: [] },
            f5: { unread: 0, messages: [] }
        };

        const DEFAULT_ROOMS = [
            { id: 'r1', title: 'Нічний Харків: розмови', desc: 'Ділимося новинами, музикою і планами на завтра.', city: 'Харків', speakers: ['Олена К.', 'Максим ІТ', 'Артем ХА'] },
            { id: 'r2', title: 'FPV, електроніка та ІТ', desc: 'Питання по прошивках, збірці та коду.', city: 'Вся Україна', speakers: ['Максим ІТ', 'Дмитро UA', 'Іван Dev'] },
            { id: 'r3', title: 'Андерграунд біти та музика', desc: 'Слухаємо і обговорюємо нові українські треки.', city: 'Львів', speakers: ['Львівська Хвиля', 'Іра Львів'] },
            { id: 'r4', title: 'Київ — вечірній чат', desc: 'Заходь поспілкуватися наживо!', city: 'Київ', speakers: ['Київ Вайб', 'Софія ОД', 'Влад'] }
        ];

        const saved = safeLoad();
        let user = (saved && saved.user) || { ...DEFAULT_USER };
        let posts = (saved && Array.isArray(saved.posts) && saved.posts.length) ? saved.posts : [...DEFAULT_POSTS];
        let notifications = (saved && saved.notifications) || [...DEFAULT_NOTIFICATIONS];
        let conversations = (saved && saved.conversations) || JSON.parse(JSON.stringify(DEFAULT_CONVERSATIONS));
        let voiceRooms = (saved && saved.voiceRooms) || [...DEFAULT_ROOMS];

        let activeTab = 'home';
        let activeCity = 'Вся Україна';
        let profileTab = 'my';
        let createFormat = 'thread';
        let uploadedPhotoData = '';
        let pollEnabled = false;
        let activeCommentPostId = null;
        let replyParentId = null;
        let sharePostId = null;
        let activeChatFriendId = null;
        let activeRoom = null;
        let micOn = false;
        let handRaised = false;
        let localStream = null;
        let speakerTimer = null;

        /* ================================
           2. ДОПОМІЖНІ ФУНКЦІЇ
        ================================ */
        function openToast(msg) {
            const c = document.getElementById('toast-container');
            const el = document.createElement('div');
            el.className = 'toast toast-anim';
            el.textContent = msg;
            c.appendChild(el);
            setTimeout(() => el.remove(), 2500);
        }

        function esc(str) {
            return String(str || '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
        }

        function formatHashtags(text) {
            return esc(text).replace(/(#[\wа-яА-ЯіІїЇєЄґҐ]+)/g, '<span class="hashtag">$1</span>');
        }

        function initials(name) {
            return (name || 'В').trim().charAt(0).toUpperCase();
        }

        function nowTime() {
            const d = new Date();
            return String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0');
        }

        function fillCitySelects() {
            ['create-city', 'edit-city', 'room-city-select'].forEach(id => {
                const el = document.getElementById(id);
                if (!el) return;
                el.innerHTML = CITIES.map(c => `<option value="${esc(c)}">${esc(c)}</option>`).join('');
            });
        }

        function updateBadges() {
            const unreadNotif = notifications.filter(n => !n.read).length;
            const nb = document.getElementById('notif-badge');
            nb.textContent = unreadNotif;
            nb.classList.toggle('hidden', unreadNotif === 0);

            const unreadMsg = Object.values(conversations).reduce((s, c) => s + (c.unread || 0), 0);
            const mb = document.getElementById('msg-badge');
            mb.textContent = unreadMsg;
            mb.classList.toggle('hidden', unreadMsg === 0);
        }

        /* ================================
           3. НАВІГАЦІЯ ТА МІСТА
        ================================ */
        function switchTab(tab) {
            activeTab = tab;
            ['home', 'video', 'search', 'notifications', 'messages', 'profile'].forEach(t => {
                const v = document.getElementById('view-' + t);
                const n = document.getElementById('nav-' + t);
                if (v) v.classList.toggle('hidden', t !== tab);
                if (n) n.classList.toggle('active', t === tab);
            });
            if (tab === 'home') renderFeed();
            if (tab === 'video') renderVideoFeed();
            if (tab === 'search') renderSearch(document.getElementById('search-input').value);
            if (tab === 'notifications') renderNotifications();
            if (tab === 'messages') { renderDmList(); renderVoiceRooms(); }
            if (tab === 'profile') renderProfile();
        }

        function renderCityChips() {
            const bar = document.getElementById('city-chips');
            bar.innerHTML = CITIES.slice(0, 8).map(city => `
                <button class="city-chip ${city === activeCity ? 'active' : ''}" onclick="selectCity('${esc(city)}')">${esc(city)}</button>
            `).join('');
        }

        function selectCity(city) {
            activeCity = city;
            renderCityChips();
            document.getElementById('video-city-label').textContent = city;
            closeCityModal();
            if (activeTab === 'home') renderFeed();
            if (activeTab === 'video') renderVideoFeed();
        }

        function openCityModal() {
            renderCityModalGrid('');
            document.getElementById('city-search-input').value = '';
            document.getElementById('modal-city').classList.remove('hidden');
        }
        function closeCityModal() {
            document.getElementById('modal-city').classList.add('hidden');
        }
        function renderCityModalGrid(q) {
            const query = (q || '').trim().toLowerCase();
            const list = query ? CITIES.filter(c => c.toLowerCase().includes(query)) : CITIES;
            document.getElementById('city-modal-grid').innerHTML = list.map(c => `
                <button class="city-list-btn ${c === activeCity ? 'active' : ''}" onclick="selectCity('${esc(c)}')">${esc(c)}</button>
            `).join('');
        }

        function filterByCity(list) {
            if (activeCity === 'Вся Україна') return list;
            return list.filter(p => p.city === activeCity || p.city === 'Вся Україна');
        }

        /* ================================
           4. СТРІЧКА ПОСТІВ ТА ОПИТУВАННЯ
        ================================ */
        function renderPoll(post) {
            if (!post.poll || !post.poll.options) return '';
            const total = post.poll.options.reduce((s, o) => s + o.votes, 0);
            const voted = post.poll.votedIndex !== null && post.poll.votedIndex !== undefined;
            return `
                <div class="poll-box">
                    ${post.poll.options.map((o, idx) => {
                        const pct = total > 0 ? Math.round((o.votes / total) * 100) : 0;
                        const chosen = post.poll.votedIndex === idx;
                        return `
                            <button class="poll-opt ${chosen ? 'chosen' : ''}" onclick="votePoll('${post.id}', ${idx})">
                                <div class="poll-fill" style="width:${voted ? pct : 0}%"></div>
                                <div class="poll-opt-content">
                                    <span>${esc(o.text)}</span>
                                    ${voted ? `<span class="poll-pct">${pct}%</span>` : ''}
                                </div>
                            </button>
                        `;
                    }).join('')}
                    <div class="poll-meta">${total} голосів ${voted ? '• Ви проголосували' : '• Натисніть, щоб проголосувати'}</div>
                </div>
            `;
        }

        function votePoll(postId, idx) {
            const p = posts.find(x => x.id === postId);
            if (!p || !p.poll) return;
            if (p.poll.votedIndex !== null && p.poll.votedIndex !== undefined) {
                openToast('Ви вже проголосували');
                return;
            }
            p.poll.votedIndex = idx;
            p.poll.options[idx].votes += 1;
            safeSave();
            openToast('Голос зараховано!');
            renderFeed();
            if (activeTab === 'profile') renderProfile();
        }

        function postCardHTML(p) {
            return `
                <article class="post-card">
                    <div class="avatar" style="background:${p.color || '#0057B7'};">${esc(initials(p.author))}</div>
                    <div class="post-body">
                        <div class="post-head">
                            <div class="post-author-wrap">
                                <span class="post-author">${esc(p.author)}</span>
                                <span class="post-handle">${esc(p.handle)}</span>
                            </div>
                            <div class="post-meta">
                                <span class="city-pill">${esc(p.city)}</span>
                                <span class="post-time">${esc(p.time)}</span>
                            </div>
                        </div>
                        <p class="post-text">${formatHashtags(p.text)}</p>
                        ${p.image ? `<div class="post-image-wrap"><img class="post-image" src="${esc(p.image)}" alt="Фото поста" onerror="this.parentElement.style.display='none'"></div>` : ''}
                        ${renderPoll(p)}
                        <div class="post-actions">
                            <button class="action-btn ${p.liked ? 'liked animate-heart' : ''}" onclick="toggleLike('${p.id}')">
                                <svg width="17" height="17" viewBox="0 0 24 24" fill="${p.liked ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="2"><path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78L12 21.23l8.84-8.84a5.5 5.5 0 0 0 0-7.78z"/></svg>
                                <span>${p.likes}</span>
                            </button>
                            <button class="action-btn" onclick="openComments('${p.id}')">
                                <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/></svg>
                                <span>${(p.comments || []).length}</span>
                            </button>
                            <button class="action-btn" onclick="repost('${p.id}')">
                                <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="17 1 21 5 17 9"/><path d="M3 11V9a4 4 0 0 1 4-4h14"/><polyline points="7 23 3 19 7 15"/><path d="M21 13v2a4 4 0 0 1-4 4H3"/></svg>
                                <span>${p.reposts || 0}</span>
                            </button>
                            <button class="action-btn ml-auto ${p.saved ? 'saved' : ''}" onclick="toggleSave('${p.id}')" aria-label="Зберегти">
                                <svg width="17" height="17" viewBox="0 0 24 24" fill="${p.saved ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="2"><path d="M19 21l-7-5-7 5V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2z"/></svg>
                            </button>
                            <button class="action-btn" onclick="openShareSheet('${p.id}')" aria-label="Поділитися">
                                <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="22" y1="2" x2="11" y2="13"/><polygon points="22 2 15 22 11 13 2 9 22 2"/></svg>
                            </button>
                        </div>
                    </div>
                </article>
            `;
        }

        function renderFeed() {
            const list = filterByCity(posts.filter(p => p.type === 'thread'));
            document.getElementById('threads-feed').innerHTML = list.length
                ? list.map(postCardHTML).join('')
                : `<div class="empty-state">У місті «${esc(activeCity)}» поки немає постів. Створіть перший!</div>`;
        }

        function renderVideoFeed() {
            const list = filterByCity(posts.filter(p => p.type === 'video'));
            const c = document.getElementById('tiktok-feed');
            if (!list.length) {
                c.innerHTML = `<div class="snap-item" style="justify-content:center; align-items:center; color:var(--text-muted); text-align:center;">У місті «${esc(activeCity)}» поки немає відео.</div>`;
                return;
            }
            c.innerHTML = list.map(v => `
                <div class="snap-item" style="background:${v.gradient || 'linear-gradient(135deg,#003a8c,#09090b,#665200)'};">
                    ${v.image ? `<img src="${esc(v.image)}" alt="" style="position:absolute; inset:0; width:100%; height:100%; object-fit:cover; opacity:0.55;">` : ''}
                    <div class="video-eq">
                        <div class="eq-bar"></div><div class="eq-bar"></div><div class="eq-bar"></div><div class="eq-bar"></div>
                    </div>
                    <div class="video-right-rail">
                        <div class="avatar" style="background:${v.color || '#0057B7'}; border:2px solid var(--ua-yellow);">${esc(initials(v.author))}</div>
                        <button class="rail-btn ${v.liked ? 'active animate-heart' : ''}" onclick="toggleLike('${v.id}')">
                            <svg width="28" height="28" viewBox="0 0 24 24" fill="${v.liked ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="2"><path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78L12 21.23l8.84-8.84a5.5 5.5 0 0 0 0-7.78z"/></svg>
                            <span>${v.likes}</span>
                        </button>
                        <button class="rail-btn" onclick="openComments('${v.id}')">
                            <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/></svg>
                            <span>${(v.comments || []).length}</span>
                        </button>
                        <button class="rail-btn ${v.saved ? 'active' : ''}" onclick="toggleSave('${v.id}')">
                            <svg width="26" height="26" viewBox="0 0 24 24" fill="${v.saved ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="2"><path d="M19 21l-7-5-7 5V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2z"/></svg>
                        </button>
                        <button class="rail-btn" onclick="openShareSheet('${v.id}')">
                            <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="22" y1="2" x2="11" y2="13"/><polygon points="22 2 15 22 11 13 2 9 22 2"/></svg>
                        </button>
                        <div class="vinyl animate-spin-slow">♪</div>
                    </div>
                    <div class="video-info">
                        <div style="display:flex; align-items:center; gap:8px; margin-bottom:6px;">
                            <span style="font-size:15px; font-weight:800;">${esc(v.handle)}</span>
                            <span class="city-pill" style="color:var(--ua-yellow);">${esc(v.city)}</span>
                        </div>
                        <p style="font-size:14px; line-height:1.4;">${formatHashtags(v.text)}</p>
                        <div class="track-pill">♪ ${esc(v.track || 'Оригінальний звук — ВУК')}</div>
                    </div>
                </div>
            `).join('');
        }

        function toggleLike(id) {
            const p = posts.find(x => x.id === id);
            if (!p) return;
            p.liked = !p.liked;
            p.likes += p.liked ? 1 : -1;
            safeSave();
            if (activeTab === 'home') renderFeed();
            if (activeTab === 'video') renderVideoFeed();
            if (activeTab === 'profile') renderProfile();
        }
        function toggleSave(id) {
            const p = posts.find(x => x.id === id);
            if (!p) return;
            p.saved = !p.saved;
            safeSave();
            openToast(p.saved ? 'Збережено в закладки' : 'Видалено із закладок');
            if (activeTab === 'home') renderFeed();
            if (activeTab === 'video') renderVideoFeed();
            if (activeTab === 'profile') renderProfile();
        }
        function repost(id) {
            const p = posts.find(x => x.id === id);
            if (!p) return;
            p.reposts = (p.reposts || 0) + 1;
            safeSave();
            openToast('Репост опубліковано!');
            if (activeTab === 'home') renderFeed();
        }

        /* ================================
           5. СТВОРЕННЯ ПОСТА
        ================================ */
        function openCreateModal() {
            document.getElementById('create-city').value = activeCity !== 'Вся Україна' ? activeCity : user.city;
            document.getElementById('modal-create').classList.remove('hidden');
        }
        function closeCreateModal() {
            document.getElementById('modal-create').classList.add('hidden');
        }
        function setCreateFormat(fmt) {
            createFormat = fmt;
            document.getElementById('fmt-thread').className = fmt === 'thread' ? 'btn-primary' : 'btn-secondary';
            document.getElementById('fmt-video').className = fmt === 'video' ? 'btn-primary' : 'btn-secondary';
            document.getElementById('video-track-wrap').classList.toggle('hidden', fmt !== 'video');
            document.getElementById('poll-toggle-wrap').classList.toggle('hidden', fmt !== 'thread');
        }
        function togglePollBuilder() {
            pollEnabled = !pollEnabled;
            document.getElementById('poll-builder').classList.toggle('hidden', !pollEnabled);
        }
        function handleImageUpload(e) {
            const file = e.target.files && e.target.files[0];
            if (!file) return;
            const reader = new FileReader();
            reader.onload = ev => {
                uploadedPhotoData = ev.target.result;
                document.getElementById('create-photo-preview').src = uploadedPhotoData;
                document.getElementById('create-photo-preview-wrap').classList.remove('hidden');
            };
            reader.readAsDataURL(file);
        }
        function clearUploadedPhoto() {
            uploadedPhotoData = '';
            document.getElementById('create-file-input').value = '';
            document.getElementById('create-photo-preview-wrap').classList.add('hidden');
        }
        function publishPost() {
            const text = document.getElementById('create-text').value.trim();
            if (!text) { openToast('Введіть текст публікації!'); return; }
            const city = document.getElementById('create-city').value;
            const url = document.getElementById('create-image-url').value.trim();
            const track = document.getElementById('create-track').value.trim();

            let poll = null;
            if (createFormat === 'thread' && pollEnabled) {
                const opts = Array.from(document.querySelectorAll('.poll-opt-input')).map(i => i.value.trim()).filter(Boolean);
                if (opts.length >= 2) poll = { votedIndex: null, options: opts.map(t => ({ text: t, votes: 0 })) };
            }

            posts.unshift({
                id: 'p_' + Date.now(), type: createFormat, city,
                author: user.name, handle: user.handle, color: '#0057B7', time: 'щойно',
                text, image: uploadedPhotoData || url,
                track: track || ('Оригінальний звук — ' + user.name),
                gradient: 'linear-gradient(135deg,#003a8c,#09090b,#665200)',
                likes: 0, liked: false, saved: false, reposts: 0, poll, comments: []
            });
            safeSave();

            document.getElementById('create-text').value = '';
            document.getElementById('create-image-url').value = '';
            document.getElementById('create-track').value = '';
            document.querySelectorAll('.poll-opt-input').forEach(i => i.value = '');
            pollEnabled = false;
            document.getElementById('poll-builder').classList.add('hidden');
            clearUploadedPhoto();
            closeCreateModal();
            openToast('Опубліковано у ВУК!');
            switchTab(createFormat === 'thread' ? 'home' : 'video');
        }

        /* ================================
           6. КОМЕНТАРІ З ГІЛКАМИ
        ================================ */
        function openComments(postId) {
            activeCommentPostId = postId;
            cancelReply();
            renderComments();
            document.getElementById('modal-comments').classList.remove('hidden');
        }
        function closeCommentsModal() {
            document.getElementById('modal-comments').classList.add('hidden');
            activeCommentPostId = null;
        }
        function startReply(parentId, handle) {
            replyParentId = parentId;
            document.getElementById('replying-target').textContent = handle;
            document.getElementById('replying-banner').classList.remove('hidden');
            const inp = document.getElementById('comment-input');
            inp.value = handle + ' ';
            inp.focus();
        }
        function cancelReply() {
            replyParentId = null;
            document.getElementById('replying-banner').classList.add('hidden');
        }
        function renderComments() {
            const p = posts.find(x => x.id === activeCommentPostId);
            const list = document.getElementById('comments-list');
            if (!p || !(p.comments || []).length) {
                list.innerHTML = `<div class="empty-state">Поки немає коментарів. Будь першим!</div>`;
                return;
            }
            const roots = p.comments.filter(c => !c.parentId);
            list.innerHTML = roots.map(c => {
                const replies = p.comments.filter(r => r.parentId === c.id);
                return `
                    <div style="margin-bottom:14px;">
                        <div style="display:flex; gap:10px;">
                            <div class="avatar avatar-sm" style="background:#0057B7;">${esc(initials(c.author))}</div>
                            <div style="flex:1;">
                                <div style="font-size:12px;"><strong>${esc(c.author)}</strong> <span style="color:var(--text-dim);">${esc(c.handle)}</span></div>
                                <div style="font-size:13px; margin-top:3px;">${esc(c.text)}</div>
                                <button onclick="startReply('${c.id}','${esc(c.handle)}')" style="font-size:11px; color:var(--text-muted); margin-top:4px;">Відповісти</button>
                            </div>
                        </div>
                        ${replies.length ? `<div style="margin-left:28px; padding-left:12px; border-left:2px solid var(--border); margin-top:8px; display:flex; flex-direction:column; gap:8px;">
                            ${replies.map(r => `
                                <div style="display:flex; gap:8px;">
                                    <div class="avatar avatar-sm" style="width:26px;height:26px;font-size:10px;background:var(--bg-surface);color:var(--ua-yellow);">${esc(initials(r.author))}</div>
                                    <div>
                                        <div style="font-size:11px;"><strong>${esc(r.author)}</strong> <span style="color:var(--text-dim);">${esc(r.handle)}</span></div>
                                        <div style="font-size:12px; margin-top:2px;">${esc(r.text)}</div>
                                    </div>
                                </div>
                            `).join('')}
                        </div>` : ''}
                    </div>
                `;
            }).join('');
        }
        function submitComment() {
            const inp = document.getElementById('comment-input');
            const text = inp.value.trim();
            const p = posts.find(x => x.id === activeCommentPostId);
            if (!text || !p) return;
            p.comments.push({ id: 'c_' + Date.now(), author: user.name, handle: user.handle, text, parentId: replyParentId });
            notifications.unshift({ id: 'n_' + Date.now(), user: user.name, text: 'залишив(ла) коментар у гілці', time: 'щойно', read: false });
            safeSave();
            inp.value = '';
            cancelReply();
            renderComments();
            updateBadges();
            if (activeTab === 'home') renderFeed();
            if (activeTab === 'video') renderVideoFeed();
        }

        /* ================================
           7. ПОДІЛИТИСЯ (BOTTOM SHEET)
        ================================ */
        function openShareSheet(postId) {
            sharePostId = postId;
            document.getElementById('share-search').value = '';
            renderShareFriends('');
            document.getElementById('modal-share').classList.remove('hidden');
        }
        function closeShareSheet() {
            document.getElementById('modal-share').classList.add('hidden');
        }
        function renderShareFriends(q) {
            const query = (q || '').trim().toLowerCase();
            const list = query ? DEFAULT_FRIENDS.filter(f => f.name.toLowerCase().includes(query)) : DEFAULT_FRIENDS;
            document.getElementById('share-friends-strip').innerHTML = list.map(f => `
                <button class="friend-share-item" onclick="sendPostToFriend('${f.id}')">
                    <div class="avatar-wrap">
                        <div class="avatar" style="background:${f.color};">${esc(initials(f.name))}</div>
                        ${f.online ? '<span class="online-dot"></span>' : ''}
                    </div>
                    <span>${esc(f.name.split(' ')[0])}</span>
                </button>
            `).join('');
        }
        function sendPostToFriend(friendId) {
            const friend = DEFAULT_FRIENDS.find(f => f.id === friendId);
            if (!friend) return;
            if (!conversations[friendId]) conversations[friendId] = { unread: 0, messages: [] };
            const post = posts.find(p => p.id === sharePostId);
            conversations[friendId].messages.push({
                from: 'me',
                text: post ? 'Поділився(лась) публікацією з ВУК' : 'Запрошую у ВУК (В УКРАЇНІ)!',
                time: nowTime(),
                sharedPost: post ? { id: post.id, author: post.author, text: post.text.slice(0, 90) } : null
            });
            safeSave();
            closeShareSheet();
            openToast('Надіслано для ' + friend.name + '!');
        }
        function copyShareLink() {
            const inp = document.createElement('input');
            inp.value = window.location.href;
            document.body.appendChild(inp);
            inp.select();
            try { document.execCommand('copy'); } catch (e) {}
            document.body.removeChild(inp);
            openToast('Посилання скопійовано!');
        }
        function shareExternal(target) {
            const txt = encodeURIComponent('Дивись цей пост у ВУК (В УКРАЇНІ)!');
            if (target === 'native' && navigator.share) {
                navigator.share({ title: 'ВУК — В УКРАЇНІ', text: 'Дивись пост у ВУК!' }).catch(() => {});
                return;
            }
            if (target === 'telegram') {
                window.open('https://t.me/share/url?url=&text=' + txt, '_blank');
                return;
            }
            if (target === 'viber') {
                window.open('viber://forward?text=' + txt, '_blank');
                return;
            }
            copyShareLink();
        }

        /* ================================
           8. ПОШУК, СПОВІЩЕННЯ, ПРОФІЛЬ
        ================================ */
        function setSearch(q) {
            document.getElementById('search-input').value = q;
            renderSearch(q);
        }
        function renderSearch(q) {
            const query = (q || '').trim().toLowerCase();
            const list = query
                ? posts.filter(p => p.text.toLowerCase().includes(query) || p.author.toLowerCase().includes(query) || p.city.toLowerCase().includes(query))
                : posts.slice(0, 4);
            document.getElementById('search-results').innerHTML = list.length
                ? list.map(postCardHTML).join('')
                : `<div class="empty-state">Нічого не знайдено за запитом «${esc(q)}»</div>`;
        }

        function renderNotifications() {
            document.getElementById('notifications-list').innerHTML = notifications.map(n => `
                <div class="notif-item ${n.read ? '' : 'unread'}">
                    <div class="notif-icon" style="color:var(--ua-yellow);">★</div>
                    <div style="flex:1;">
                        <div style="font-size:13px;"><strong>${esc(n.user)}</strong> ${esc(n.text)}</div>
                        <div style="font-size:11px; color:var(--text-dim); margin-top:3px;">${esc(n.time)}</div>
                    </div>
                    ${n.read ? '' : '<span class="unread-dot"></span>'}
                </div>
            `).join('');
            updateBadges();
        }
        function markAllNotificationsRead() {
            notifications.forEach(n => n.read = true);
            safeSave();
            renderNotifications();
            openToast('Усі сповіщення прочитано');
        }

        function setProfileTab(tab) {
            profileTab = tab;
            ['my', 'saved', 'liked'].forEach(t => document.getElementById('ptab-' + t).classList.toggle('active', t === tab));
            renderProfile();
        }
        function renderProfile() {
            document.getElementById('profile-name').textContent = user.name;
            document.getElementById('profile-handle').textContent = user.handle;
            document.getElementById('profile-city-top').textContent = user.city;
            document.getElementById('profile-bio').textContent = user.bio;
            document.getElementById('profile-avatar').textContent = initials(user.name);
            document.getElementById('profile-followers').textContent = user.followers;

            const my = posts.filter(p => p.handle === user.handle);
            const sv = posts.filter(p => p.saved);
            const lk = posts.filter(p => p.liked);
            document.getElementById('profile-posts-count').textContent = my.length;
            document.getElementById('profile-saved-count').textContent = sv.length;

            const list = profileTab === 'my' ? my : profileTab === 'saved' ? sv : lk;
            document.getElementById('profile-posts').innerHTML = list.length
                ? list.map(postCardHTML).join('')
                : `<div class="empty-state">У цьому розділі поки порожньо.</div>`;
        }
        function openEditProfileModal() {
            document.getElementById('edit-name').value = user.name;
            document.getElementById('edit-handle').value = user.handle;
            document.getElementById('edit-city').value = user.city;
            document.getElementById('edit-bio').value = user.bio;
            document.getElementById('modal-edit-profile').classList.remove('hidden');
        }
        function closeEditProfileModal() {
            document.getElementById('modal-edit-profile').classList.add('hidden');
        }
        function saveProfile() {
            const name = document.getElementById('edit-name').value.trim();
            let handle = document.getElementById('edit-handle').value.trim();
            if (!name || !handle) { openToast('Заповніть ім’я та нікнейм'); return; }
            if (!handle.startsWith('@')) handle = '@' + handle;
            user = { ...user, name, handle, city: document.getElementById('edit-city').value, bio: document.getElementById('edit-bio').value.trim() };
            safeSave();
            closeEditProfileModal();
            renderProfile();
            openToast('Профіль оновлено!');
        }

        /* ================================
           9. ОСОБИСТІ ПОВІДОМЛЕННЯ (ДІРЕКТ)
        ================================ */
        function setMsgSegment(seg) {
            document.getElementById('seg-chats').classList.toggle('active', seg === 'chats');
            document.getElementById('seg-voice').classList.toggle('active', seg === 'voice');
            document.getElementById('msg-chats-panel').classList.toggle('hidden', seg !== 'chats');
            document.getElementById('msg-voice-panel').classList.toggle('hidden', seg !== 'voice');
        }
        function renderDmList() {
            const q = (document.getElementById('dm-search').value || '').trim().toLowerCase();
            const list = q ? DEFAULT_FRIENDS.filter(f => f.name.toLowerCase().includes(q)) : DEFAULT_FRIENDS;
            document.getElementById('dm-list').innerHTML = list.map(f => {
                const conv = conversations[f.id] || { unread: 0, messages: [] };
                const last = conv.messages[conv.messages.length - 1];
                return `
                    <button class="chat-item" onclick="openChat('${f.id}')">
                        <div class="avatar-wrap">
                            <div class="avatar" style="background:${f.color};">${esc(initials(f.name))}</div>
                            ${f.online ? '<span class="online-dot"></span>' : ''}
                        </div>
                        <div class="chat-info">
                            <div class="chat-name-row">
                                <span class="chat-name">${esc(f.name)}</span>
                                <span class="chat-time">${last ? esc(last.time) : ''}</span>
                            </div>
                            <div class="chat-preview">${last ? esc(last.text) : 'Почніть діалог...'}</div>
                        </div>
                        ${conv.unread > 0 ? `<span class="chat-unread">${conv.unread}</span>` : ''}
                    </button>
                `;
            }).join('');
            updateBadges();
        }
        function openChat(friendId) {
            activeChatFriendId = friendId;
            const f = DEFAULT_FRIENDS.find(x => x.id === friendId);
            if (!f) return;
            if (!conversations[friendId]) conversations[friendId] = { unread: 0, messages: [] };
            conversations[friendId].unread = 0;
            safeSave();
            document.getElementById('chat-header-name').textContent = f.name;
            document.getElementById('chat-header-status').textContent = f.online ? 'в мережі' : 'був(ла) нещодавно';
            const av = document.getElementById('chat-header-avatar');
            av.style.background = f.color;
            av.textContent = initials(f.name);
            renderChatMessages();
            renderDmList();
            document.getElementById('chat-overlay').classList.remove('hidden');
        }
        function closeChat() {
            document.getElementById('chat-overlay').classList.add('hidden');
            activeChatFriendId = null;
        }
        function renderChatMessages() {
            const box = document.getElementById('chat-messages');
            const conv = conversations[activeChatFriendId];
            if (!conv || !conv.messages.length) {
                box.innerHTML = `<div class="empty-state">Напишіть перше повідомлення!</div>`;
                return;
            }
            box.innerHTML = conv.messages.map(m => `
                <div class="bubble ${m.from === 'me' ? 'me' : 'them'}">
                    <div>${esc(m.text)}</div>
                    ${m.sharedPost ? `
                        <div class="shared-post-card" onclick="closeChat(); switchTab('home');">
                            <div style="font-size:11px; font-weight:700; color:var(--ua-yellow);">${esc(m.sharedPost.author)}</div>
                            <div style="font-size:12px; margin-top:2px;">${esc(m.sharedPost.text)}</div>
                        </div>
                    ` : ''}
                    <div style="font-size:10px; opacity:0.65; text-align:right; margin-top:4px;">${esc(m.time)}</div>
                </div>
            `).join('');
            box.scrollTop = box.scrollHeight;
        }
        function sendChatMessage() {
            const inp = document.getElementById('chat-input');
            const text = inp.value.trim();
            if (!text || !activeChatFriendId) return;
            const fid = activeChatFriendId;
            conversations[fid].messages.push({ from: 'me', text, time: nowTime() });
            inp.value = '';
            safeSave();
            renderChatMessages();

            setTimeout(() => {
                const replies = ['О, круто! 👍', 'Згоден на всі 100% 🇺🇦', 'Зараз гляну!', 'Класна ідея, тримаймо зв’язок!'];
                conversations[fid].messages.push({ from: 'them', text: replies[Math.floor(Math.random() * replies.length)], time: nowTime() });
                if (activeChatFriendId !== fid) conversations[fid].unread = (conversations[fid].unread || 0) + 1;
                safeSave();
                if (activeChatFriendId === fid) renderChatMessages();
                renderDmList();
            }, 900);
        }

        /* ================================
           10. ГОЛОСОВІ КІМНАТИ ТА ДЗВІНКИ
        ================================ */
        function renderVoiceRooms() {
            document.getElementById('voice-rooms-list').innerHTML = voiceRooms.map(r => `
                <div class="room-card">
                    <div class="room-top">
                        <span class="live-badge"><span class="live-dot"></span> НАЖИВО</span>
                        <span class="city-pill">${esc(r.city)}</span>
                    </div>
                    <div class="room-title">${esc(r.title)}</div>
                    <div class="room-desc">${esc(r.desc)}</div>
                    <div class="room-footer">
                        <div class="room-avatars">
                            ${r.speakers.slice(0, 4).map(s => `<div class="avatar" style="background:#0057B7;">${esc(initials(s))}</div>`).join('')}
                        </div>
                        <button class="join-btn" onclick="joinVoiceRoom('${r.id}')">Приєднатися</button>
                    </div>
                </div>
            `).join('');
        }
        function openCreateRoomModal() {
            document.getElementById('room-city-select').value = activeCity !== 'Вся Україна' ? activeCity : user.city;
            document.getElementById('modal-create-room').classList.remove('hidden');
        }
        function closeCreateRoomModal() {
            document.getElementById('modal-create-room').classList.add('hidden');
        }
        function createVoiceRoom() {
            const title = document.getElementById('room-title-input').value.trim();
            if (!title) { openToast('Введіть назву кімнати'); return; }
            const desc = document.getElementById('room-desc-input').value.trim() || 'Вільне спілкування наживо';
            const city = document.getElementById('room-city-select').value;
            const room = { id: 'r_' + Date.now(), title, desc, city, speakers: [user.name, 'Олена К.'] };
            voiceRooms.unshift(room);
            safeSave();
            document.getElementById('room-title-input').value = '';
            document.getElementById('room-desc-input').value = '';
            closeCreateRoomModal();
            renderVoiceRooms();
            joinVoiceRoom(room.id);
        }
        function startDirectCall() {
            const f = DEFAULT_FRIENDS.find(x => x.id === activeChatFriendId);
            if (!f) return;
            activeRoom = { id: 'call_' + f.id, title: 'Дзвінок: ' + f.name, city: f.city, speakers: [f.name, user.name] };
            openVoiceRoomUI();
        }
        function joinVoiceRoom(roomId) {
            const r = voiceRooms.find(x => x.id === roomId);
            if (!r) return;
            activeRoom = r;
            openVoiceRoomUI();
        }
        function openVoiceRoomUI() {
            micOn = false;
            handRaised = false;
            document.getElementById('vr-title').textContent = activeRoom.title;
            document.getElementById('vr-meta').textContent = 'НАЖИВО • ' + activeRoom.city;
            document.getElementById('mini-room-title').textContent = activeRoom.title;
            document.getElementById('vr-mic-btn').classList.remove('active');
            document.getElementById('vr-mic-label').textContent = 'Вимкнено';
            document.getElementById('vr-hand-btn').classList.remove('active');
            document.getElementById('voice-mini-bar').classList.add('hidden');
            document.getElementById('voice-room-overlay').classList.remove('hidden');
            renderVoiceStage(0);

            clearInterval(speakerTimer);
            let idx = 0;
            speakerTimer = setInterval(() => {
                if (!activeRoom) return;
                idx = (idx + 1) % activeRoom.speakers.length;
                renderVoiceStage(idx);
            }, 2200);
        }
        function renderVoiceStage(activeIdx) {
            if (!activeRoom) return;
            const list = activeRoom.speakers.includes(user.name) ? activeRoom.speakers : [...activeRoom.speakers, user.name];
            document.getElementById('voice-stage').innerHTML = list.map((name, i) => {
                const isMe = name === user.name;
                const speaking = isMe ? micOn : (i === activeIdx);
                return `
                    <div class="speaker-tile">
                        <div class="speaker-avatar ${speaking ? 'speaking-ring' : ''}" style="background:${isMe ? 'linear-gradient(135deg,#0057B7,#FFD700)' : '#1c1c1e'};">
                            ${esc(initials(name))}
                            ${isMe && handRaised ? '<span style="position:absolute;top:-4px;right:-4px;font-size:18px;">✋</span>' : ''}
                        </div>
                        <div class="speaker-name">${esc(isMe ? 'Ви' : name)}</div>
                        <div class="speaker-role">${speaking ? 'Говорить...' : 'Слухає'}</div>
                    </div>
                `;
            }).join('');
        }
        async function toggleVoiceMic() {
            micOn = !micOn;
            if (micOn) {
                try {
                    if (navigator.mediaDevices && navigator.mediaDevices.getUserMedia) {
                        localStream = await navigator.mediaDevices.getUserMedia({ audio: true });
                    }
                    openToast('Мікрофон увімкнено');
                } catch (e) {
                    openToast('Мікрофон увімкнено (демо-режим)');
                }
            } else {
                if (localStream) {
                    localStream.getTracks().forEach(t => t.stop());
                    localStream = null;
                }
                openToast('Мікрофон вимкнено');
            }
            document.getElementById('vr-mic-btn').classList.toggle('active', micOn);
            document.getElementById('vr-mic-label').textContent = micOn ? 'Увімкнено' : 'Вимкнено';
            renderVoiceStage(0);
        }
        function toggleRaiseHand() {
            handRaised = !handRaised;
            document.getElementById('vr-hand-btn').classList.toggle('active', handRaised);
            openToast(handRaised ? 'Ви підняли руку' : 'Руку опущено');
            renderVoiceStage(0);
        }
        function sendReaction(emoji) {
            const shell = document.querySelector('#voice-room-overlay .fullscreen-shell');
            const el = document.createElement('div');
            el.className = 'floating-emoji';
            el.textContent = emoji;
            el.style.left = (20 + Math.random() * 60) + '%';
            shell.appendChild(el);
            setTimeout(() => el.remove(), 2200);
        }
        function minimizeVoiceRoom() {
            document.getElementById('voice-room-overlay').classList.add('hidden');
            if (activeRoom) document.getElementById('voice-mini-bar').classList.remove('hidden');
        }
        function restoreVoiceRoom() {
            document.getElementById('voice-mini-bar').classList.add('hidden');
            document.getElementById('voice-room-overlay').classList.remove('hidden');
        }
        function leaveVoiceRoom() {
            clearInterval(speakerTimer);
            if (localStream) {
                localStream.getTracks().forEach(t => t.stop());
                localStream = null;
            }
            activeRoom = null;
            micOn = false;
            handRaised = false;
            document.getElementById('voice-room-overlay').classList.add('hidden');
            document.getElementById('voice-mini-bar').classList.add('hidden');
            openToast('Ви вийшли з голосової кімнати');
        }

        /* ================================
           11. ІНІЦІАЛІЗАЦІЯ
        ================================ */
        document.getElementById('search-input').addEventListener('input', e => renderSearch(e.target.value));
        document.getElementById('city-search-input').addEventListener('input', e => renderCityModalGrid(e.target.value));
        document.getElementById('share-search').addEventListener('input', e => renderShareFriends(e.target.value));
        document.getElementById('dm-search').addEventListener('input', () => renderDmList());
        document.getElementById('chat-input').addEventListener('keydown', e => { if (e.key === 'Enter') sendChatMessage(); });
        document.getElementById('comment-input').addEventListener('keydown', e => { if (e.key === 'Enter') submitComment(); });

        window.onload = function () {
            fillCitySelects();
            renderCityChips();
            renderFeed();
            renderDmList();
            renderVoiceRooms();
            updateBadges();
        };
    </script>
</body>
</html>

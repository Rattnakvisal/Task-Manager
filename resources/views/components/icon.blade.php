@props(['name', 'class' => 'h-5 w-5'])

<svg {{ $attributes->merge(['class' => 'web-icon '.$class]) }} xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
    @switch($name)
        @case('layout-dashboard')
            <rect x="3" y="3" width="8" height="10" rx="2.5" data-icon-fill />
            <rect x="13" y="3" width="8" height="6" rx="2" />
            <rect x="13" y="11" width="8" height="10" rx="2.5" data-icon-fill />
            <rect x="3" y="15" width="8" height="6" rx="2" />
            @break

        @case('kanban')
            <rect x="3" y="3" width="18" height="18" rx="3" data-icon-fill />
            <rect x="6.5" y="6.5" width="3" height="11" rx="1" fill="currentColor" stroke="none" />
            <rect x="10.5" y="6.5" width="3" height="7" rx="1" fill="currentColor" stroke="none" opacity="0.75" />
            <rect x="14.5" y="6.5" width="3" height="9" rx="1" fill="currentColor" stroke="none" />
            @break

        @case('project')
            <path d="M3 7.5A2.5 2.5 0 0 1 5.5 5h4.2l1.8 2h7A2.5 2.5 0 0 1 21 9.5v8a2.5 2.5 0 0 1-2.5 2.5h-13A2.5 2.5 0 0 1 3 17.5Z" data-icon-fill />
            <path d="M8 13h8" />
            <path d="M8 16h5" />
            @break

        @case('calendar')
            <rect x="3" y="4.5" width="18" height="16.5" rx="3" data-icon-fill />
            <path d="M3 9.5h18" />
            <path d="M8 2.5v4" />
            <path d="M16 2.5v4" />
            <circle cx="8.5" cy="13.5" r="1" fill="currentColor" stroke="none" />
            <circle cx="12" cy="13.5" r="1" fill="currentColor" stroke="none" />
            <circle cx="15.5" cy="13.5" r="1" fill="currentColor" stroke="none" />
            <circle cx="8.5" cy="17" r="1" fill="currentColor" stroke="none" />
            <circle cx="12" cy="17" r="1" fill="currentColor" stroke="none" />
            @break

        @case('flag')
            <path d="M5 21V4" />
            <path d="M5 4.5h12.5a1 1 0 0 1 .84 1.54L16.4 9l1.94 2.96a1 1 0 0 1-.84 1.54H5Z" data-icon-fill />
            @break

        @case('analytics')
            <rect x="4" y="13" width="3.5" height="7" rx="1.2" data-icon-fill />
            <rect x="10.25" y="9" width="3.5" height="11" rx="1.2" data-icon-fill />
            <rect x="16.5" y="5" width="3.5" height="15" rx="1.2" data-icon-fill />
            <path d="M3 20h18" />
            @break

        @case('user')
            <circle cx="12" cy="7.5" r="3.75" data-icon-fill />
            <path d="M5 20a7 7 0 0 1 14 0Z" data-icon-fill />
            @break

        @case('users')
            <circle cx="9.5" cy="7.5" r="3.25" data-icon-fill />
            <path d="M3.5 20a6 6 0 0 1 12 0" data-icon-fill />
            <circle cx="16.5" cy="8.5" r="2.5" />
            <path d="M17.5 14.5A5 5 0 0 1 21 19.5" />
            @break

        @case('clock')
            <circle cx="12" cy="12" r="9" data-icon-fill />
            <path d="M12 7.5V12l3 2" />
            @break

        @case('circle')
            <circle cx="12" cy="12" r="8.5" data-icon-fill />
            <circle cx="12" cy="12" r="2.5" fill="currentColor" stroke="none" />
            @break

        @case('more-vertical')
            <circle cx="12" cy="5.5" r="1.5" fill="currentColor" stroke="none" />
            <circle cx="12" cy="12" r="1.5" fill="currentColor" stroke="none" />
            <circle cx="12" cy="18.5" r="1.5" fill="currentColor" stroke="none" />
            @break

        @case('more-horizontal')
            <circle cx="5.5" cy="12" r="1.5" fill="currentColor" stroke="none" />
            <circle cx="12" cy="12" r="1.5" fill="currentColor" stroke="none" />
            <circle cx="18.5" cy="12" r="1.5" fill="currentColor" stroke="none" />
            @break

        @case('settings')
            <path d="M12 3.25a1.5 1.5 0 0 1 1.44 1.09l.25.88a1.5 1.5 0 0 0 2.01.95l.84-.36a1.5 1.5 0 0 1 1.95.74l.62 1.08a1.5 1.5 0 0 1-.42 2.03l-.72.52a1.5 1.5 0 0 0 0 2.44l.72.52a1.5 1.5 0 0 1 .42 2.03l-.62 1.08a1.5 1.5 0 0 1-1.95.74l-.84-.36a1.5 1.5 0 0 0-2.01.95l-.25.88A1.5 1.5 0 0 1 12 20.75a1.5 1.5 0 0 1-1.44-1.09l-.25-.88a1.5 1.5 0 0 0-2.01-.95l-.84.36a1.5 1.5 0 0 1-1.95-.74l-.62-1.08a1.5 1.5 0 0 1 .42-2.03l.72-.52a1.5 1.5 0 0 0 0-2.44l-.72-.52a1.5 1.5 0 0 1-.42-2.03l.62-1.08a1.5 1.5 0 0 1 1.95-.74l.84.36a1.5 1.5 0 0 0 2.01-.95l.25-.88A1.5 1.5 0 0 1 12 3.25Z" data-icon-fill />
            <circle cx="12" cy="12" r="2.75" />
            @break

        @case('activity')
            <rect x="3" y="4" width="18" height="16" rx="3.5" data-icon-fill />
            <path d="M5.5 12h3l2-4.5 3 9 2-4.5h3" />
            @break

        @case('bell')
            <path d="M18 9a6 6 0 1 0-12 0c0 5.5-2.5 7-2.5 8.5h17C20.5 16 18 14.5 18 9Z" data-icon-fill />
            <path d="M9.8 20.5a2.4 2.4 0 0 0 4.4 0" />
            <path d="M12 2.5v.8" />
            @break

        @case('check')
            <path d="m5 12.5 4.5 4.5L19 7.5" stroke-width="2.2" />
            @break

        @case('check-circle')
            <circle cx="12" cy="12" r="9" data-icon-fill />
            <path d="m8.5 12.2 2.3 2.3 4.7-5" stroke-width="2" />
            @break

        @case('badge-check')
            <path d="M12 2.75 14.8 4.4l3.2.25.95 3.05 1.95 2.8-1.35 2.95-.65 3.2-3.2.8L12 21l-3.7-2.55-3.2-.8-.65-3.2L3.1 11.5l1.95-2.8L6 5.65l3.2-.25Z" data-icon-fill />
            <path d="m8.8 12.2 2.2 2.2 4.4-4.6" stroke-width="2" />
            @break

        @case('task-logo')
            <rect width="18" height="18" x="3" y="3" rx="5" data-icon-fill />
            <path d="m8 12.2 2.7 2.7L16.5 9" stroke-width="2.1" />
            @break

        @case('clipboard')
            <path d="M9 4.5H6.5A2.5 2.5 0 0 0 4 7v12a2.5 2.5 0 0 0 2.5 2.5h11A2.5 2.5 0 0 0 20 19V7a2.5 2.5 0 0 0-2.5-2.5H15" data-icon-fill />
            <rect width="6.5" height="3.5" x="8.75" y="2.5" rx="1.2" data-icon-fill />
            <path d="M8.5 11.5h7" />
            <path d="M8.5 15.5h4.5" />
            @break

        @case('edit')
            <path d="M16.5 3.5a2.12 2.12 0 0 1 3 3L8.25 17.75 4 19l1.25-4.25Z" data-icon-fill />
            <path d="M14.5 5.5l3 3" />
            <path d="M12 20h8" />
            @break

        @case('filter')
            <path d="M3.5 4.5h17l-6.5 7.75V19l-4 1.5v-8.25Z" data-icon-fill />
            @break

        @case('grid')
            <rect width="7.5" height="7.5" x="3" y="3" rx="2" data-icon-fill />
            <rect width="7.5" height="7.5" x="13.5" y="3" rx="2" />
            <rect width="7.5" height="7.5" x="13.5" y="13.5" rx="2" data-icon-fill />
            <rect width="7.5" height="7.5" x="3" y="13.5" rx="2" />
            @break

        @case('play-circle')
            <circle cx="12" cy="12" r="9" data-icon-fill />
            <path d="m10 8.5 5.8 3.5-5.8 3.5Z" fill="currentColor" />
            @break

        @case('chart-pie')
            <path d="M12 3a9 9 0 1 0 9 9h-9Z" data-icon-fill />
            <path d="M14.5 2.8A7.5 7.5 0 0 1 21.2 9.5h-6.7Z" data-icon-fill />
            @break

        @case('inbox')
            <path d="M4.8 4.8A2 2 0 0 1 6.7 3.5h10.6a2 2 0 0 1 1.9 1.3L21 12v6a2.5 2.5 0 0 1-2.5 2.5h-13A2.5 2.5 0 0 1 3 18v-6Z" data-icon-fill />
            <path d="M3 12.5h5.5l1.5 2.5h4l1.5-2.5H21" />
            @break

        @case('list')
            <rect x="3" y="5" width="3" height="3" rx="1" data-icon-fill />
            <rect x="3" y="10.5" width="3" height="3" rx="1" data-icon-fill />
            <rect x="3" y="16" width="3" height="3" rx="1" data-icon-fill />
            <path d="M9.5 6.5H21" />
            <path d="M9.5 12H21" />
            <path d="M9.5 17.5H21" />
            @break

        @case('layers')
            <path d="m12 3 9 4.5-9 4.5-9-4.5Z" data-icon-fill />
            <path d="m3 12 9 4.5 9-4.5" />
            <path d="m3 16.5 9 4.5 9-4.5" />
            @break

        @case('plus')
            <path d="M5 12h14" stroke-width="2.1" />
            <path d="M12 5v14" stroke-width="2.1" />
            @break

        @case('search')
            <circle cx="10.75" cy="10.75" r="7.25" data-icon-fill />
            <path d="m20.5 20.5-4.35-4.35" stroke-width="2.1" />
            @break

        @case('trash')
            <path d="M4 6.5h16" />
            <path d="M9 6.5V4.5a1.5 1.5 0 0 1 1.5-1.5h3A1.5 1.5 0 0 1 15 4.5v2" />
            <path d="M6 6.5h12l-.85 12.15A2 2 0 0 1 15.16 20.5H8.84a2 2 0 0 1-1.99-1.85Z" data-icon-fill />
            <path d="M10 10.5v6" />
            <path d="M14 10.5v6" />
            @break

        @case('logout')
            <path d="M14 4h4a2.5 2.5 0 0 1 2.5 2.5v11A2.5 2.5 0 0 1 18 20h-4" />
            <path d="M10 16.5 14.5 12 10 7.5" />
            <path d="M14.5 12H3.5" />
            @break

        @case('x')
            <path d="M18 6 6 18" stroke-width="2.1" />
            <path d="m6 6 12 12" stroke-width="2.1" />
            @break

        @case('pin')
            <path d="M12 16v5.5" />
            <path d="M6.5 16h11v-1.6a2 2 0 0 0-1-1.73l-1.5-.87V6.5h1a1.25 1.25 0 0 0 0-2.5H8a1.25 1.25 0 0 0 0 2.5h1v5.3l-1.5.87a2 2 0 0 0-1 1.73Z" data-icon-fill />
            @break

        @case('sparkles')
            <path d="m12 3-1.8 5.2a2 2 0 0 1-1.25 1.25L3.75 11.25l5.2 1.8a2 2 0 0 1 1.25 1.25L12 19.5l1.8-5.2a2 2 0 0 1 1.25-1.25l5.2-1.8-5.2-1.8a2 2 0 0 1-1.25-1.25Z" data-icon-fill />
            <path d="M19 3.5v3M20.5 5h-3" />
            <path d="M5 17v2.5M6.25 18.25h-2.5" />
            @break

        @case('download')
            <path d="M4 16v2.5A2.5 2.5 0 0 0 6.5 21h11a2.5 2.5 0 0 0 2.5-2.5V16" />
            <path d="M12 3.5v11.5" />
            <path d="m7.5 10.5 4.5 4.5 4.5-4.5" />
            @break

        @case('globe')
            <circle cx="12" cy="12" r="9" data-icon-fill />
            <path d="M3.5 12h17" />
            <path d="M12 3a13.5 13.5 0 0 1 3.6 9A13.5 13.5 0 0 1 12 21a13.5 13.5 0 0 1-3.6-9A13.5 13.5 0 0 1 12 3Z" />
            @break

        @case('command')
            <rect x="3" y="4" width="18" height="16" rx="3.5" data-icon-fill />
            <path d="m8 10 2.5 2L8 14" />
            <path d="M12.5 14H16" />
            @break

        @case('bot')
            <rect width="16" height="12" x="4" y="7.5" rx="3.5" data-icon-fill />
            <path d="M12 7.5V4.5" />
            <circle cx="12" cy="3.5" r="1" fill="currentColor" stroke="none" />
            <path d="M2 13.5h2" />
            <path d="M20 13.5h2" />
            <circle cx="9.25" cy="13.5" r="1" fill="currentColor" stroke="none" />
            <circle cx="14.75" cy="13.5" r="1" fill="currentColor" stroke="none" />
            @break

        @case('zap')
            <path d="M13 2.5 4 13.5h7.2L10.3 21.5 20 10.5h-7.2Z" data-icon-fill />
            @break

        @case('refresh-cw')
            <path d="M20 5.5v4h-4" />
            <path d="M4 18.5v-4h4" />
            <path d="M5.2 9.5a7.5 7.5 0 0 1 12.6-2.4L20 9.5" />
            <path d="M18.8 14.5a7.5 7.5 0 0 1-12.6 2.4L4 14.5" />
            @break

        @case('wand')
            <path d="m18.5 3.5 2 2-13 13-2-2Z" data-icon-fill />
            <path d="M15.5 6.5l2 2" />
            <path d="M8 4.5v3M9.5 6h-3" />
            <path d="M19 14v3M20.5 15.5h-3" />
            @break

        @case('arrow-left')
            <path d="m11 18-6-6 6-6" />
            <path d="M19 12H5" />
            @break

        @case('arrow-right')
            <path d="M5 12h14" />
            <path d="m13 6 6 6-6 6" />
            @break

        @case('copy')
            <rect width="12.5" height="12.5" x="8.5" y="8.5" rx="2.5" data-icon-fill />
            <path d="M5 15.5H4.5A2.5 2.5 0 0 1 2 13V4.5A2.5 2.5 0 0 1 4.5 2H13a2.5 2.5 0 0 1 2.5 2.5V5" />
            @break

        @case('share')
            <circle cx="17.5" cy="5.5" r="2.5" data-icon-fill />
            <circle cx="6.5" cy="12" r="2.5" data-icon-fill />
            <circle cx="17.5" cy="18.5" r="2.5" data-icon-fill />
            <path d="m8.7 10.7 6.6-3.9" />
            <path d="m8.7 13.3 6.6 3.9" />
            @break

        @case('tag')
            <path d="M11.6 3H5a2 2 0 0 0-2 2v6.6a2 2 0 0 0 .59 1.41l7.4 7.4a2 2 0 0 0 2.83 0l6.58-6.58a2 2 0 0 0 0-2.83l-7.4-7.4A2 2 0 0 0 11.6 3Z" data-icon-fill />
            <circle cx="7.5" cy="7.5" r="1.2" fill="currentColor" stroke="none" />
            @break

        @case('book')
            <path d="M4.5 19V5.5A2.5 2.5 0 0 1 7 3h12.5v17.5H7A2.5 2.5 0 0 1 4.5 18Z" data-icon-fill />
            <path d="M4.5 18A2.5 2.5 0 0 1 7 15.5h12.5" />
            <path d="M8.5 7.5h7" />
            <path d="M8.5 11h5" />
            @break

        @case('folder')
            <path d="M3 7a2.5 2.5 0 0 1 2.5-2.5h4l2 2h7A2.5 2.5 0 0 1 21 9v9a2.5 2.5 0 0 1-2.5 2.5h-13A2.5 2.5 0 0 1 3 18Z" data-icon-fill />
            @break

        @case('flask')
            <path d="M9.5 3v5.6a2 2 0 0 1-.27 1L4.6 18.2A1.8 1.8 0 0 0 6.18 21h11.64a1.8 1.8 0 0 0 1.58-2.8l-4.63-8.6a2 2 0 0 1-.27-1V3" data-icon-fill />
            <path d="M8 3h8" />
            <path d="M6.8 15.5h10.4" />
            @break

        @case('columns')
            <rect width="18" height="18" x="3" y="3" rx="3" data-icon-fill />
            <path d="M12 3v18" />
            @break

        @case('eye')
            <path d="M2.25 12s3.5-6.5 9.75-6.5S21.75 12 21.75 12 18.25 18.5 12 18.5 2.25 12 2.25 12Z" data-icon-fill />
            <circle cx="12" cy="12" r="2.75" />
            @break

        @case('chevron-down')
            <path d="m6 9 6 6 6-6" />
            @break

        @case('chevron-left')
            <path d="m15 6-6 6 6 6" />
            @break

        @case('chevron-right')
            <path d="m9 6 6 6-6 6" />
            @break

        @case('briefcase')
            <rect x="3" y="7" width="18" height="13" rx="2.5" data-icon-fill />
            <path d="M8.5 7V5.2A1.7 1.7 0 0 1 10.2 3.5h3.6a1.7 1.7 0 0 1 1.7 1.7V7" />
            <path d="M3 12h18" />
            @break

        @case('home')
            <path d="M4 10.5 12 4l8 6.5V19a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2Z" data-icon-fill />
            <path d="M9.5 21v-6.5h5V21" />
            @break

        @case('code')
            <rect x="3" y="4" width="18" height="16" rx="3.5" data-icon-fill />
            <path d="m9.5 9.5-2.5 2.5 2.5 2.5" />
            <path d="m14.5 9.5 2.5 2.5-2.5 2.5" />
            @break

        @case('palette')
            <path d="M12 3a9 9 0 0 0 0 18 2 2 0 0 0 2-2 1.8 1.8 0 0 1 1.8-1.8h1.7A3.5 3.5 0 0 0 21 13.7C21 7.8 17 3 12 3Z" data-icon-fill />
            <circle cx="7.5" cy="11.5" r="1.1" fill="currentColor" stroke="none" />
            <circle cx="10.5" cy="7.5" r="1.1" fill="currentColor" stroke="none" />
            <circle cx="15" cy="8" r="1.1" fill="currentColor" stroke="none" />
            @break

        @case('credit-card')
            <rect x="2.5" y="5" width="19" height="14" rx="3" data-icon-fill />
            <path d="M2.5 9.5h19" />
            <path d="M6.5 14.5h4" />
            @break

        @case('timer')
            <path d="M10 2.5h4" />
            <path d="M12 14l3-3" />
            <circle cx="12" cy="14" r="7.5" data-icon-fill />
            <path d="M12 6.5v-2" />
            @break

        @case('flame')
            <path d="M12 2.75c1.6 2.3 4.8 4.6 4.8 9.25a4.8 4.8 0 1 1-9.6 0c0-2.1.8-4 2.1-5.6.3 1.4 1.1 2.2 2.1 2.6-.4-2.1-.1-4.3.6-6.25Z" data-icon-fill />
            @break

        @case('shield')
            <path d="M12 3 5 6v5.5c0 4.6 3 8.4 7 9.5 4-1.1 7-4.9 7-9.5V6l-7-3Z" data-icon-fill />
            <path d="m9.5 12.2 1.8 1.8 3.5-3.8" />
            @break
    @endswitch
</svg>

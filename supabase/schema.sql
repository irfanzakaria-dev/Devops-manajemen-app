-- ============================================================================
-- DevOps Management App - Supabase PostgreSQL Schema
-- Jalankan seluruh script ini di Supabase Dashboard -> SQL Editor -> New Query
-- ============================================================================

-- Ekstensi UUID
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. Tabel Anggota Tim & Peran (Team Members & Roles)
CREATE TABLE IF NOT EXISTS public.team_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  username TEXT NOT NULL,
  display_name TEXT NOT NULL,
  avatar_url TEXT DEFAULT '',
  role TEXT NOT NULL CHECK (role IN ('lead', 'developer', 'qa')),
  workspace TEXT NOT NULL,
  selected_repos TEXT[] DEFAULT '{}',
  last_active TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (username, workspace)
);

-- 2. Tabel Catatan Kerja Tim (Work Notes - Sync 2 Arah dengan SQLite)
CREATE TABLE IF NOT EXISTS public.work_notes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  workspace TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT DEFAULT '',
  category TEXT NOT NULL DEFAULT 'Fitur Baru',
  assigned_role TEXT NOT NULL DEFAULT 'developer',
  author_name TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'todo' CHECK (status IN ('todo', 'in_progress', 'ready_for_qa', 'done')),
  priority TEXT NOT NULL DEFAULT 'Sedang',
  git_branch TEXT DEFAULT 'main',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE
);

-- 3. Tabel Pengajuan & Persetujuan Rilis (Release Handoff: Dev -> QA -> Lead)
CREATE TABLE IF NOT EXISTS public.release_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  workspace TEXT NOT NULL,
  repo_name TEXT NOT NULL,
  version_tag TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT DEFAULT '',
  submitted_by TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending_qa' CHECK (status IN ('pending_qa', 'qa_passed', 'qa_rejected', 'approved', 'rejected')),
  qa_notes TEXT DEFAULT '',
  qa_by TEXT DEFAULT '',
  approved_by TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Tabel Pengingat & Jadwal Kerja (Reminders Backup)
CREATE TABLE IF NOT EXISTS public.reminders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  workspace TEXT NOT NULL,
  username TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT DEFAULT '',
  hour INTEGER NOT NULL,
  minute INTEGER NOT NULL,
  is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  category TEXT NOT NULL DEFAULT 'Standup',
  days_summary TEXT NOT NULL DEFAULT 'Senin - Jumat',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Index untuk performa query berdasarkan workspace
CREATE INDEX IF NOT EXISTS idx_work_notes_workspace ON public.work_notes(workspace);
CREATE INDEX IF NOT EXISTS idx_release_requests_workspace ON public.release_requests(workspace);
CREATE INDEX IF NOT EXISTS idx_team_members_workspace ON public.team_members(workspace);

-- Aktifkan Row Level Security (RLS)
ALTER TABLE public.team_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.work_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.release_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reminders ENABLE ROW LEVEL SECURITY;

-- Policy akses API (menggunakan Anon Key karena autentikasi utama memakai GitHub PAT)
DROP POLICY IF EXISTS "Allow workspace access team_members" ON public.team_members;
CREATE POLICY "Allow workspace access team_members"
  ON public.team_members FOR ALL TO anon, authenticated
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow workspace access work_notes" ON public.work_notes;
CREATE POLICY "Allow workspace access work_notes"
  ON public.work_notes FOR ALL TO anon, authenticated
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow workspace access release_requests" ON public.release_requests;
CREATE POLICY "Allow workspace access release_requests"
  ON public.release_requests FOR ALL TO anon, authenticated
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow workspace access reminders" ON public.reminders;
CREATE POLICY "Allow workspace access reminders"
  ON public.reminders FOR ALL TO anon, authenticated
  USING (true) WITH CHECK (true);

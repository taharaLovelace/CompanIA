-- CompanIA Phase 1 Initial Schema
-- Enables pgvector and creates core authentication and organization tables.

CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE users (
    id UUID PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    display_name VARCHAR(120) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(32) NOT NULL DEFAULT 'OWNER',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE companies (
    id UUID PRIMARY KEY,
    owner_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(120) NOT NULL,
    slug VARCHAR(120) NOT NULL UNIQUE,
    description TEXT,
    vault_path VARCHAR(500),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_companies_owner_user_id ON companies (owner_user_id);

CREATE TABLE rooms (
    id UUID PRIMARY KEY,
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) NOT NULL,
    room_type VARCHAR(32) NOT NULL DEFAULT 'DEPARTMENT',
    map_x INT NOT NULL DEFAULT 0,
    map_y INT NOT NULL DEFAULT 0,
    map_width INT NOT NULL DEFAULT 4,
    map_height INT NOT NULL DEFAULT 4,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_rooms_company_slug UNIQUE (company_id, slug)
);

CREATE INDEX idx_rooms_company_id ON rooms (company_id);

CREATE TABLE agents (
    id UUID PRIMARY KEY,
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    room_id UUID REFERENCES rooms(id) ON DELETE SET NULL,
    manager_agent_id UUID REFERENCES agents(id) ON DELETE SET NULL,
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) NOT NULL,
    role_title VARCHAR(120) NOT NULL,
    avatar_key VARCHAR(64) NOT NULL DEFAULT 'default',
    system_prompt TEXT,
    skills JSONB NOT NULL DEFAULT '[]'::jsonb,
    runtime_type VARCHAR(32) NOT NULL DEFAULT 'LOCAL_PTY',
    runtime_command VARCHAR(255),
    working_directory VARCHAR(500),
    status VARCHAR(32) NOT NULL DEFAULT 'IDLE',
    context_usage_percent SMALLINT NOT NULL DEFAULT 0
        CONSTRAINT chk_agents_context_usage CHECK (context_usage_percent BETWEEN 0 AND 100),
    desk_x INT NOT NULL DEFAULT 0,
    desk_y INT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_agents_company_slug UNIQUE (company_id, slug)
);

CREATE INDEX idx_agents_company_id ON agents (company_id);
CREATE INDEX idx_agents_room_id ON agents (room_id);
CREATE INDEX idx_agents_manager_agent_id ON agents (manager_agent_id);

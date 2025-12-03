-- Grist Table Schema for SwiftUI Cloudflare Dashboard
-- This creates the complete database structure for Grist integration

-- Table for Cloudflare zones
CREATE TABLE cloudflare_zones (
    id SERIAL PRIMARY KEY,
    grist_id INTEGER UNIQUE,
    user_id TEXT NOT NULL,
    zone_id TEXT UNIQUE NOT NULL,
    zone_name TEXT NOT NULL,
    status TEXT DEFAULT 'active',
    plan TEXT DEFAULT 'free',
    name_servers TEXT[],
    original_name_servers TEXT[],
    created_on TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_on TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    activated_on TIMESTAMP,
    meta JSONB DEFAULT '{}',
    settings JSONB DEFAULT '{}',
    is_paused BOOLEAN DEFAULT false,
    development_mode BOOLEAN DEFAULT false,
    analytics_data JSONB DEFAULT '{}'
);

-- Table for DNS records
CREATE TABLE cloudflare_dns_records (
    id SERIAL PRIMARY KEY,
    grist_id INTEGER UNIQUE,
    zone_id TEXT NOT NULL REFERENCES cloudflare_zones(zone_id) ON DELETE CASCADE,
    record_id TEXT UNIQUE NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('A', 'AAAA', 'CNAME', 'MX', 'TXT', 'NS', 'PTR', 'SRV', 'LOC')),
    name TEXT NOT NULL,
    content TEXT NOT NULL,
    ttl INTEGER DEFAULT 1,
    proxiable BOOLEAN DEFAULT true,
    proxied BOOLEAN DEFAULT false,
    priority INTEGER,
    locked BOOLEAN DEFAULT false,
    created_on TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    modified_on TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    meta JSONB DEFAULT '{}',
    data JSONB DEFAULT '{}'
);

-- Table for user access tokens
CREATE TABLE grist_access_tokens (
    id SERIAL PRIMARY KEY,
    user_id TEXT NOT NULL,
    access_token TEXT NOT NULL,
    refresh_token TEXT,
    token_type TEXT DEFAULT 'Bearer',
    expires_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    permissions TEXT[] DEFAULT '{}',
    metadata JSONB DEFAULT '{}'
);

-- Table for zone analytics summary
CREATE TABLE cloudflare_analytics (
    id SERIAL PRIMARY KEY,
    grist_id INTEGER UNIQUE,
    zone_id TEXT NOT NULL REFERENCES cloudflare_zones(zone_id) ON DELETE CASCADE,
    date DATE NOT NULL,
    queries_total INTEGER DEFAULT 0,
    queries_cached INTEGER DEFAULT 0,
    bandwidth_total BIGINT DEFAULT 0,
    bandwidth_cached BIGINT DEFAULT 0,
    uniq_visitors INTEGER DEFAULT 0,
    uniq_cached INTEGER DEFAULT 0,
    countries JSONB DEFAULT '{}',
    threats_blocked INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Grist-specific metadata table
CREATE TABLE grist_metadata (
    id SERIAL PRIMARY KEY,
    table_name TEXT NOT NULL,
    column_name TEXT NOT NULL,
    grist_type TEXT NOT NULL,
    swift_type TEXT NOT NULL,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for performance
CREATE INDEX idx_zones_user_id ON cloudflare_zones(user_id);
CREATE INDEX idx_zones_status ON cloudflare_zones(status);
CREATE INDEX idx_zones_created ON cloudflare_zones(created_on);
CREATE INDEX idx_dns_zone_id ON cloudflare_dns_records(zone_id);
CREATE INDEX idx_dns_type ON cloudflare_dns_records(type);
CREATE INDEX idx_dns_name ON cloudflare_dns_records(name);
CREATE INDEX idx_analytics_zone_date ON cloudflare_analytics(zone_id, date);
CREATE INDEX idx_tokens_user_active ON grist_access_tokens(user_id, is_active);

-- Grist-compatible views
CREATE OR REPLACE VIEW zones_view AS
SELECT 
    id as grist_id,
    user_id,
    zone_id,
    zone_name,
    status,
    plan,
    created_on,
    updated_on,
    is_paused,
    name_servers,
    meta->>'step' as step,
    meta->>'wildcard_proxiable' as wildcard_proxiable
FROM cloudflare_zones;

CREATE OR REPLACE VIEW dns_records_view AS
SELECT 
    id as grist_id,
    zone_id,
    record_id,
    type,
    name,
    content,
    ttl,
    proxiable,
    proxied,
    priority,
    locked,
    created_on,
    modified_on
FROM cloudflare_dns_records;

CREATE OR REPLACE VIEW analytics_summary AS
SELECT 
    a.id as grist_id,
    z.zone_name,
    a.date,
    a.queries_total,
    a.queries_cached,
    (a.bandwidth_cached::float / CASE WHEN a.bandwidth_total > 0 THEN a.bandwidth_total ELSE 1 END * 100) as cache_hit_percentage,
    a.uniq_visitors,
    a.threats_blocked
FROM cloudflare_zones z
JOIN cloudflare_analytics a ON z.zone_id = a.zone_id
WHERE a.date >= CURRENT_DATE - INTERVAL '30 days';

-- Grist table configuration
INSERT INTO grist_metadata (table_name, column_name, grist_type, swift_type) VALUES
('cloudflare_zones', 'zone_id', 'Text', 'String'),
('cloudflare_zones', 'zone_name', 'Text', 'String'),
('cloudflare_zones', 'status', 'Choice', 'String'),
('cloudflare_zones', 'plan', 'Choice', 'String'),
('cloudflare_zones', 'created_on', 'DateTime', 'Date'),
('cloudflare_zones', 'is_paused', 'Bool', 'Bool');

-- Sample Grist-compatible data insertion
INSERT INTO cloudflare_zones (grist_id, zone_id, zone_name, status, plan, name_servers, meta)
VALUES 
(1, 'zone123', 'example.com', 'active', 'free', 
 '{"ns1.example.com", "ns2.example.com"}',
 '{"step": 4, "wildcard_proxiable": true, "custom_certificate_quota": 0}');

INSERT INTO cloudflare_dns_records (grist_id, zone_id, record_id, type, name, content, ttl, proxied)
VALUES 
(1, 'zone123', 'rec456', 'A', 'api', '192.0.2.1', 300, true),
(2, 'zone123', 'rec789', 'CNAME', 'www', 'example.com', 1, false);

INSERT INTO cloudflare_analytics (grist_id, zone_id, date, queries_total, bandwidth_total, uniq_visitors)
VALUES 
(1, 'zone123', CURRENT_DATE, 15420, 1073741824, 2341);

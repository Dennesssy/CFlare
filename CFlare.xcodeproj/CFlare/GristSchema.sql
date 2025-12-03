-- Grist Table Schema for CFlare - macOS Cloudflare Dashboard
-- This creates the complete database structure for Grist integration

-- Create schema for Cloudflare data
CREATE SCHEMA IF NOT EXISTS cloudflare;
SET search_path TO cloudflare;

-- Table for Cloudflare zones
CREATE TABLE IF NOT EXISTS cloudflare_zones (
    id SERIAL PRIMARY KEY,
    grist_id INTEGER UNIQUE,
    user_id TEXT NOT NULL,
    zone_id TEXT UNIQUE NOT NULL,
    zone_name TEXT NOT NULL,
    status TEXT DEFAULT 'active' CHECK (status IN ('active', 'pending', 'moved', 'deleted', 'deactivated')),
    plan TEXT DEFAULT 'free' CHECK (plan IN ('free', 'pro', 'business', 'enterprise')),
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
CREATE TABLE IF NOT EXISTS cloudflare_dns_records (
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

-- Table for user access tokens (Grist authentication)
CREATE TABLE IF NOT EXISTS grist_access_tokens (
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
CREATE TABLE IF NOT EXISTS cloudflare_analytics (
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

-- Table for DNS analytics (per record)
CREATE TABLE IF NOT EXISTS cloudflare_dns_analytics (
    id SERIAL PRIMARY KEY,
    grist_id INTEGER UNIQUE,
    record_id TEXT NOT NULL REFERENCES cloudflare_dns_records(record_id) ON DELETE CASCADE,
    date DATE NOT NULL,
    queries_total INTEGER DEFAULT 0,
    queries_cached INTEGER DEFAULT 0,
    unique_visitors INTEGER DEFAULT 0,
    average_response_time INTEGER DEFAULT 0,
    error_count INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Table for user permissions and roles
CREATE TABLE IF NOT EXISTS user_permissions (
    id SERIAL PRIMARY KEY,
    user_id TEXT NOT NULL,
    permission_level TEXT NOT NULL CHECK (permission_level IN ('admin', 'editor', 'viewer')),
    zone_id TEXT DEFAULT NULL REFERENCES cloudflare_zones(zone_id), -- NULL for global permissions
    granted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    granted_by TEXT NOT NULL,
    metadata JSONB DEFAULT '{}'
);

-- Table for audit logs
CREATE TABLE IF NOT EXISTS audit_logs (
    id SERIAL PRIMARY KEY,
    user_id TEXT NOT NULL,
    action TEXT NOT NULL,
    entity_id TEXT NOT NULL,
    entity_type TEXT NOT NULL,
    old_values JSONB DEFAULT '{}',
    new_values JSONB DEFAULT '{}',
    ip_address INET,
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB DEFAULT '{}'
);

-- Grist-specific metadata table
CREATE TABLE IF NOT EXISTS grist_metadata (
    id SERIAL PRIMARY KEY,
    table_name TEXT NOT NULL,
    column_name TEXT NOT NULL,
    grist_type TEXT NOT NULL,
    swift_type TEXT NOT NULL,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for performance optimization
CREATE INDEX IF NOT EXISTS idx_zones_user_id ON cloudflare_zones(user_id);
CREATE INDEX IF NOT EXISTS idx_zones_status ON cloudflare_zones(status);
CREATE INDEX IF NOT EXISTS idx_zones_plan ON cloudflare_zones(plan);
CREATE INDEX IF NOT EXISTS idx_zones_created ON cloudflare_zones(created_on);
CREATE INDEX IF NOT EXISTS idx_zones_name_search ON cloudflare_zones USING gin(zone_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_dns_zone_id ON cloudflare_dns_records(zone_id);
CREATE INDEX IF NOT EXISTS idx_dns_type ON cloudflare_dns_records(type);
CREATE INDEX IF NOT EXISTS idx_dns_name ON cloudflare_dns_records(name);
CREATE INDEX IF NOT EXISTS idx_dns_record_id ON cloudflare_dns_records(record_id);
CREATE INDEX IF NOT EXISTS idx_analytics_zone_date ON cloudflare_analytics(zone_id, date);
CREATE INDEX IF NOT EXISTS idx_dns_analytics_record_date ON cloudflare_dns_analytics(record_id, date);
CREATE INDEX IF NOT EXISTS idx_tokens_user_active ON grist_access_tokens(user_id, is_active);
CREATE INDEX IF NOT EXISTS idx_permissions_user ON user_permissions(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_user_action ON audit_logs(user_id, action);
CREATE INDEX IF NOT EXISTS idx_audit_created ON audit_logs(created_at);

-- Grist-compatible views
CREATE OR REPLACE VIEW zones_grist_view AS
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
    meta->>'wildcard_proxiable' as wildcard_proxiable,
    meta->>'custom_certificate_quota' as custom_certificate_quota,
    meta->>'page_rule_quota' as page_rule_quota
FROM cloudflare_zones;

CREATE OR REPLACE VIEW dns_records_grist_view AS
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

CREATE OR REPLACE VIEW analytics_grist_view AS
SELECT 
    a.id as grist_id,
    z.user_id,
    z.zone_name,
    a.date,
    a.queries_total,
    a.queries_cached,
    (CASE 
        WHEN a.queries_total > 0 THEN 
            ROUND((a.queries_cached::float / a.queries_total * 100), 2)
        ELSE 0 END
    ) as cache_hit_percentage,
    a.bandwidth_total,
    a.uniq_visitors,
    a.threats_blocked
FROM cloudflare_zones z
JOIN cloudflare_analytics a ON z.zone_id = a.zone_id
WHERE a.date >= CURRENT_DATE - INTERVAL '30 days';

-- Grant permissions for Grist API access
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA cloudflare TO grist_api;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA cloudflare TO grist_api;

-- Sample Grist-compatible data insertion
INSERT INTO cloudflare_zones (grist_id, user_id, zone_id, zone_name, status, plan, name_servers, meta)
VALUES 
(1, 'user_demo', 'zone_demo_123', 'example.com', 'active', 'free', 
 '{"ns1.example.com", "ns2.example.com"}',
 '{"step": 4, "wildcard_proxiable": true, "custom_certificate_quota": 0, "page_rule_quota": 10}'
);

INSERT INTO cloudflare_dns_records (grist_id, zone_id, record_id, type, name, content, ttl, proxied, proxiable)
VALUES 
(1, 'zone_demo_123', 'record_demo_1', 'A', 'www', '192.0.2.1', 300, true, true),
(2, 'zone_demo_123', 'record_demo_2', 'A', 'api', '192.0.2.2', 1, true, true),
(3, 'zone_demo_123', 'record_demo_3', 'CNAME', 'blog', 'example.net', 1, false, true);

INSERT INTO cloudflare_analytics (grist_id, zone_id, date, queries_total, queries_cached, bandwidth_total, uniq_visitors)
VALUES 
(1, 'zone_demo_123', '2024-12-01', 15420, 13250, 1073741824, 2341),
(2, 'zone_demo_123', '2024-12-02', 14200, 11900, 952680000, 2156),
(3, 'zone_demo_123', '2024-12-03', 16890, 14530, 1153430400, 2487);

INSERT INTO grist_metadata (table_name, column_name, grist_type, swift_type)
VALUES 
('zones_grist_view', 'grist_id', 'Int', 'Int'),
('zones_grist_view', 'user_id', 'Text', 'String'),
('zones_grist_view', 'zone_id', 'Text', 'String'),
('zones_grist_view', 'zone_name', 'Text', 'String'),
('zones_grist_view', 'status', 'Choice', 'String'),
('zones_grist_view', 'plan', 'Choice', 'String'),
('zones_grist_view', 'created_on', 'DateTime', 'Date');

INSERT INTO grist_access_tokens (user_id, access_token, token_type, is_active, metadata)
VALUES 
('user_demo', 'demo_token_abc123', 'Bearer', true, 
 '{"description": "Demo access token for CFlare macOS app"}'
);

-- Performance statistics function
CREATE OR REPLACE FUNCTION get_zone_performance_stats(
    zone_id_param TEXT,
    start_date DATE DEFAULT CURRENT_DATE - INTERVAL '30 days',
    end_date DATE DEFAULT CURRENT_DATE
) RETURNS TABLE (
    date DATE,
    queries_total BIGINT,
    queries_cached BIGINT,
    cache_hit_ratio NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        a.date,
        a.queries_total,
        a.queries_cached,
        CASE 
            WHEN a.queries_total > 0 THEN 
                ROUND((a.queries_cached::NUMERIC / a.queries_total) * 100, 2)
            ELSE 0
        END AS cache_hit_ratio
    FROM cloudflare_analytics a
    WHERE a.zone_id = zone_id_param 
        AND a.date BETWEEN start_date AND end_date
    ORDER BY a.date DESC;
END;
$$ LANGUAGE plpgsql;

-- Function to get active zones with statistics
CREATE OR REPLACE FUNCTION get_active_zones_with_stats(user_id_param TEXT)
RETURNS TABLE (
    zone_id TEXT,
    zone_name TEXT,
    status TEXT,
    plan TEXT,
    dns_records_count BIGINT,
    last_updated TIMESTAMP
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        z.zone_id,
        z.zone_name,
        z.status,
        z.plan,
        COUNT(DISTINCT r.id) as dns_records_count,
        GREATEST(z.updated_on, MAX(r.modified_on)) as last_updated
    FROM cloudflare_zones z
    LEFT JOIN cloudflare_dns_records r ON z.zone_id = r.zone_id
    WHERE z.user_id = user_id_param AND z.status = 'active'
    GROUP BY z.zone_id, z.zone_name, z.status, z.plan, z.updated_on
    ORDER BY z.zone_name;
END;
$$ LANGUAGE plpgsql;

-- Function to audit zone changes
CREATE OR REPLACE FUNCTION audit_zone_change(
    user_id_param TEXT,
    zone_id_param TEXT,
    action_param TEXT,
    old_values JSONB,
    new_values JSONB,
    ip_address INET DEFAULT NULL,
    user_agent TEXT DEFAULT NULL
) RETURNS VOID AS $$
BEGIN
    INSERT INTO audit_logs (user_id, action, entity_id, entity_type, old_values, new_values, ip_address, user_agent)
    VALUES (user_id_param, action_param, zone_id_param, 'zone', old_values, new_values, ip_address, user_agent);
END;
$$ LANGUAGE plpgsql;

-- Grant permissions to Grist API role
GRANT SELECT ON ALL TABLES IN SCHEMA cloudflare TO grist_api;
GRANT SELECT ON ALL VIEWS IN SCHEMA cloudflare TO grist_api;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA cloudflare TO grist_api;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA cloudflare TO grist_api;

-- Create indexes for performance monitoring
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

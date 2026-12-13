CREATE TABLE categories (
    id   SMALLINT PRIMARY KEY,
    name VARCHAR(40) NOT NULL UNIQUE
);

CREATE TABLE severities (
    id   SMALLINT PRIMARY KEY,
    name VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE statuses (
    id      SMALLINT PRIMARY KEY,
    name    VARCHAR(20) NOT NULL UNIQUE,
    is_open BOOLEAN NOT NULL
);

CREATE TABLE users (
    id         SERIAL PRIMARY KEY,
    login      VARCHAR(32) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE incidents (
    id          SERIAL PRIMARY KEY,
    title       VARCHAR(60) NOT NULL CHECK (length(title) > 0),
    description VARCHAR(120) NOT NULL DEFAULT '',
    category_id SMALLINT NOT NULL REFERENCES categories (id),
    severity_id SMALLINT NOT NULL REFERENCES severities (id),
    status_id   SMALLINT NOT NULL REFERENCES statuses (id),
    detected_at TIMESTAMP NOT NULL,
    asset       VARCHAR(40) NOT NULL DEFAULT '',
    reporter    VARCHAR(30) NOT NULL DEFAULT '',
    assignee    VARCHAR(30) NOT NULL DEFAULT '',
    resolution  VARCHAR(80) NOT NULL DEFAULT '',
    created_by  INTEGER REFERENCES users (id) ON DELETE SET NULL
);

CREATE INDEX incidents_detected_idx ON incidents (detected_at);
CREATE INDEX incidents_status_severity_idx ON incidents (status_id, severity_id);

CREATE TABLE audit_log (
    id        SERIAL PRIMARY KEY,
    user_id   INTEGER REFERENCES users (id) ON DELETE SET NULL,
    logged_at TIMESTAMP NOT NULL DEFAULT now(),
    action    VARCHAR(200) NOT NULL
);

INSERT INTO categories (id, name) VALUES
    (1, 'Вредоносное ПО'), (2, 'Фишинг'), (3, 'НСД'), (4, 'Утечка данных'),
    (5, 'DoS/DDoS'), (6, 'Нарушение политики'), (7, 'Прочее');

INSERT INTO severities (id, name) VALUES
    (1, 'Низкий'), (2, 'Средний'), (3, 'Высокий'), (4, 'Критический');

INSERT INTO statuses (id, name, is_open) VALUES
    (1, 'Новый', TRUE), (2, 'В работе', TRUE), (3, 'Устранён', FALSE), (4, 'Закрыт', FALSE);

INSERT INTO users(login) VALUES ('anna'), ('ivan'), ('oleg');

CREATE FUNCTION log_change() RETURNS trigger AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        INSERT INTO audit_log(action) VALUES ('Удалён инцидент №' || OLD.id);
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO audit_log(user_id, action) VALUES (NEW.created_by, 'Добавлен инцидент №' || NEW.id);
    ELSE
        INSERT INTO audit_log(action) VALUES ('Изменён инцидент №' || NEW.id);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER incident_changes AFTER INSERT OR UPDATE OR DELETE
ON incidents FOR EACH ROW EXECUTE FUNCTION log_change();

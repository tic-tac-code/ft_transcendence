-- PostgreSQL 18 reference design, not an application migration.
-- Run once in a scratch database through pgAdmin or psql -v ON_ERROR_STOP=1.
-- All objects live in db_proposal; public tables and docs/DB.sql are untouched.
-- Re-running fails rather than silently accepting a different existing structure.
-- Seed the catalogs with actual application assets before registering users.
-- Adopt approved parts through Prisma models and committed migrations per module.

BEGIN;

CREATE SCHEMA db_proposal;
SET LOCAL search_path = db_proposal, pg_catalog;

-- Catalog rows are developer-managed. Do not remove assets still used by users.
-- Users can select an existing profile picture, not upload or register their own.
CREATE TABLE profile_pic (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    path text NOT NULL UNIQUE CHECK (btrim(path) <> '')
);

CREATE TABLE theme (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    path text NOT NULL UNIQUE CHECK (btrim(path) <> ''),
    is_default boolean NOT NULL DEFAULT false
);

CREATE UNIQUE INDEX theme_one_default_idx ON theme (is_default) WHERE is_default;

-- The pool is small and curated, so ORDER BY random() is sufficient here.
CREATE FUNCTION random_profile_pic_id() RETURNS integer
LANGUAGE plpgsql VOLATILE
SET search_path = db_proposal, pg_catalog
AS $$
DECLARE
    selected_id integer;
BEGIN
    SELECT id INTO selected_id FROM profile_pic ORDER BY random() LIMIT 1;
    IF selected_id IS NULL THEN
        RAISE EXCEPTION 'Seed profile_pic before registering users'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN selected_id;
END;
$$;

CREATE FUNCTION default_theme_id() RETURNS integer
LANGUAGE plpgsql STABLE
SET search_path = db_proposal, pg_catalog
AS $$
DECLARE
    selected_id integer;
BEGIN
    SELECT id INTO selected_id FROM theme WHERE is_default;
    IF selected_id IS NULL THEN
        RAISE EXCEPTION 'Seed a default theme before registering users'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN selected_id;
END;
$$;

-- A null password_hash supports OAuth-only accounts. The backend must create a
-- password credential or OAuth identity as part of the registration transaction.
-- Hash passwords with Argon2id in the backend; SQL must never receive plaintext.
CREATE TABLE app_user (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    username text NOT NULL CHECK (username = btrim(username) AND username <> ''),
    email text NOT NULL CHECK (email = btrim(email) AND email <> ''),
    password_hash text CHECK (
        password_hash IS NULL OR password_hash LIKE '$argon2id$%'
    ),
    profile_pic_id integer NOT NULL DEFAULT random_profile_pic_id()
        REFERENCES profile_pic (id) ON DELETE RESTRICT,
    theme_id integer NOT NULL DEFAULT default_theme_id()
        REFERENCES theme (id) ON DELETE RESTRICT,
    created_at timestamptz NOT NULL DEFAULT now()
);

-- Proposed policy: email and username uniqueness are case-insensitive.
-- Validate email syntax and username length/characters in both frontend/backend.
CREATE UNIQUE INDEX app_user_username_idx ON app_user (lower(username));
CREATE UNIQUE INDEX app_user_email_idx ON app_user (lower(email));
CREATE INDEX app_user_profile_pic_idx ON app_user (profile_pic_id);
CREATE INDEX app_user_theme_idx ON app_user (theme_id);

CREATE TABLE oauth_identity (
    provider text NOT NULL CHECK (provider = '42'),
    provider_user_id text NOT NULL CHECK (btrim(provider_user_id) <> ''),
    user_id uuid NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (provider, provider_user_id),
    UNIQUE (user_id, provider)
);

-- Proposed session-store contract, not a drop-in schema for a chosen adapter:
-- the cookie holds an opaque cryptographically random token; persist only its
-- SHA-256 digest. Check expiry/revocation on every authenticated request/event.
CREATE TABLE user_session (
    token_hash bytea PRIMARY KEY CHECK (octet_length(token_hash) = 32),
    user_id uuid NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    CHECK (expires_at > created_at),
    CHECK (revoked_at IS NULL OR revoked_at >= created_at)
);

CREATE INDEX user_session_user_idx ON user_session (user_id);
CREATE INDEX user_session_expiry_idx ON user_session (expires_at);

-- Undirected pairs use UUID ordering so (A, B) and (B, A) cannot coexist.
CREATE TABLE friendship (
    user_low_id uuid NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    user_high_id uuid NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_low_id, user_high_id),
    CHECK (user_low_id < user_high_id)
);

CREATE INDEX friendship_high_user_idx ON friendship (user_high_id);

-- Each row records who can revoke the block. Either direction blocks both users.
CREATE TABLE user_block (
    blocker_id uuid NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    blocked_id uuid NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (blocker_id, blocked_id),
    CHECK (blocker_id <> blocked_id)
);

CREATE INDEX user_block_blocked_idx ON user_block (blocked_id);

CREATE FUNCTION are_users_blocked(user_a uuid, user_b uuid) RETURNS boolean
LANGUAGE sql STABLE
SET search_path = db_proposal, pg_catalog
AS $$
    SELECT EXISTS (
        SELECT 1 FROM user_block
        WHERE (blocker_id = user_a AND blocked_id = user_b)
           OR (blocker_id = user_b AND blocked_id = user_a)
    );
$$;

-- A row means pending. Accept, deny and cancel remove it; no status/history.
CREATE TABLE friendship_request (
    requester_id uuid NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    receiver_id uuid NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (requester_id, receiver_id),
    CHECK (requester_id <> receiver_id)
);

CREATE UNIQUE INDEX friendship_request_pair_idx ON friendship_request (
    LEAST(requester_id, receiver_id), GREATEST(requester_id, receiver_id)
);
CREATE INDEX friendship_request_incoming_idx
    ON friendship_request (receiver_id, created_at);

-- A chat is only a container. Participants of any count live in chat_user.
-- Its owner record is either game_match (the match itself) or private_chat
-- (the two users who jointly own the conversation).
CREATE TABLE chat (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now()
);

-- Both users are equal co-owners; low/high is UUID order, not a role.
-- Retain the pair's chat when unfriended/blocked; re-friending reuses its history.
CREATE TABLE private_chat (
    chat_id uuid PRIMARY KEY REFERENCES chat (id) ON DELETE CASCADE,
    user_low_id uuid NOT NULL REFERENCES app_user (id) ON DELETE RESTRICT,
    user_high_id uuid NOT NULL REFERENCES app_user (id) ON DELETE RESTRICT,
    UNIQUE (user_low_id, user_high_id),
    CHECK (user_low_id < user_high_id)
);

CREATE INDEX private_chat_high_user_idx ON private_chat (user_high_id);

-- Membership is independent of connections, open chat windows, and current
-- permission to read/send. Keep memberships when a window closes or a user
-- disconnects, and keep private memberships across unfriend/block operations.
CREATE TABLE chat_user (
    chat_id uuid NOT NULL REFERENCES chat (id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES app_user (id) ON DELETE RESTRICT,
    joined_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (chat_id, user_id)
);

CREATE INDEX chat_user_user_idx ON chat_user (user_id, chat_id);

CREATE TABLE message (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    chat_id uuid NOT NULL,
    sender_id uuid NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    content varchar(150) NOT NULL CHECK (btrim(content) <> ''),
    FOREIGN KEY (chat_id, sender_id) REFERENCES chat_user (chat_id, user_id)
        ON DELETE CASCADE
);

CREATE INDEX message_history_idx ON message (chat_id, created_at, id);

-- Rounds, winner and end time remain null until finalization. A scalar winner,
-- linked to match_user below, replaces a boolean flag on every participant.
CREATE TABLE game_match (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    chat_id uuid NOT NULL UNIQUE REFERENCES chat (id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    ended_at timestamptz,
    rounds integer CHECK (rounds >= 0),
    winner_user_id uuid,
    CHECK (
        (ended_at IS NULL AND rounds IS NULL AND winner_user_id IS NULL)
        OR
        (ended_at IS NOT NULL AND rounds IS NOT NULL AND winner_user_id IS NOT NULL
            AND ended_at >= created_at)
    )
);

CREATE INDEX game_match_unfinished_idx
    ON game_match (created_at) WHERE ended_at IS NULL;

-- Result rows are written when the match finishes, not as the live roster.
-- Retain match history: account deletion needs an explicit anonymization policy
-- instead of silently cascading deletion through historical participants.
CREATE TABLE match_user (
    match_id uuid NOT NULL REFERENCES game_match (id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES app_user (id) ON DELETE RESTRICT,
    points integer NOT NULL CHECK (points >= 0),
    bust integer NOT NULL CHECK (bust >= 0),
    flip integer NOT NULL CHECK (flip >= 0),
    PRIMARY KEY (match_id, user_id)
);

CREATE INDEX match_user_user_idx ON match_user (user_id, match_id);

-- Deferred so the winner and all result rows can be written in one transaction
-- in either order. Every completed match must have exactly one participant winner.
ALTER TABLE game_match ADD CONSTRAINT game_match_winner_fk
    FOREIGN KEY (id, winner_user_id) REFERENCES match_user (match_id, user_id)
    DEFERRABLE INITIALLY DEFERRED;

-- Every committed chat has exactly one owner record: a private_chat row for
-- both co-owners, or a game_match row. The deferred checks let the chat and its
-- owner record be created in the same transaction. Locking the chat row
-- serializes concurrent claims from either table.
CREATE FUNCTION assert_chat_has_one_owner(target_chat_id uuid) RETURNS void
LANGUAGE plpgsql
SET search_path = db_proposal, pg_catalog
AS $$
DECLARE
    owner_count integer;
BEGIN
    IF target_chat_id IS NULL THEN
        RETURN;
    END IF;
    PERFORM 1 FROM chat WHERE id = target_chat_id FOR UPDATE;
    IF NOT FOUND THEN
        RETURN; -- The chat was deleted; its owner rows cascaded with it.
    END IF;
    SELECT (SELECT count(*) FROM private_chat WHERE chat_id = target_chat_id)
         + (SELECT count(*) FROM game_match WHERE chat_id = target_chat_id)
      INTO owner_count;
    IF owner_count <> 1 THEN
        RAISE EXCEPTION 'Chat % must have exactly one owner (private_chat or game_match); found %',
            target_chat_id, owner_count USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

CREATE FUNCTION ensure_chat_has_one_owner() RETURNS trigger
LANGUAGE plpgsql
SET search_path = db_proposal, pg_catalog
AS $$
BEGIN
    IF TG_TABLE_NAME = 'chat' THEN
        PERFORM assert_chat_has_one_owner(NEW.id);
        RETURN NULL;
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        PERFORM assert_chat_has_one_owner(NEW.chat_id);
    END IF;
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM assert_chat_has_one_owner(OLD.chat_id);
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER chat_one_owner
    AFTER INSERT OR UPDATE OF id ON chat
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION ensure_chat_has_one_owner();

CREATE CONSTRAINT TRIGGER private_chat_one_owner
    AFTER INSERT OR UPDATE OF chat_id OR DELETE ON private_chat
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION ensure_chat_has_one_owner();

CREATE CONSTRAINT TRIGGER game_match_one_owner
    AFTER INSERT OR UPDATE OF chat_id OR DELETE ON game_match
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION ensure_chat_has_one_owner();

COMMIT;

-- BACKEND TRANSACTION CONTRACTS (not automatically enforced by these tables)
--
-- Seed catalogs:
--   Insert the real profile-picture/theme paths. Mark the basic theme is_default.
--   Omit profile_pic_id/theme_id during registration to use the database defaults;
--   accept only existing catalog IDs when a user chooses or changes a selection.
--
-- Social operations:
--   Lock both app_user rows in UUID order (SELECT ... ORDER BY id FOR UPDATE).
--   Use this same lock protocol for requests, accept, unfriend, block, unblock, and
--   private chat read/send authorization so operations cannot race past a block.
--   Check are_users_blocked(actor_id, other_id) for pairwise interactions regardless
--   of who initiated them, including friend requests and direct match invites.
--   Requests also reject an existing friendship.
--   Accept: verify the caller is the receiver and the pair is not blocked;
--     create friendship, create/reuse the pair's private chat, ensure exactly the
--     pair's two chat_user rows exist, and delete the request in one transaction.
--   Unfriend: delete friendship only. Hide chat/history from both users.
--   Block: insert the caller's directional block, delete friendship and any pending
--     request in either direction, but retain the chat, memberships and messages.
--   Unblock: delete only the row with blocker_id = authenticated caller and
--     blocked_id = other user. If the opposite row remains, both users are still
--     blocked. When the last block is removed, do not recreate the friendship.
--
-- Chat authorization:
--   Direct client access to these tables is not allowed; no row-level security or
--   HTTP/WebSocket authorization is implemented by this reference schema.
--   Private: both co-owners have the same read/send permissions; chat_user must
--     hold exactly those two users. Require friendship and no block for both
--     operations, including on open sockets. The recipient need not be online
--     to receive a message in the stored conversation.
--   Match: the match owns the chat; players are members, not owners. Create the
--     chat, game_match and one chat_user row per player who joined (2..N) in one
--     transaction from the authoritative roster, regardless of open windows.
--     Lock game_match while authorizing reads/sends/finalization; only roster users
--     may read/send and only while ended_at IS NULL. Exclude messages between
--     blocked pairs from both match-chat reads and live delivery.
--   Stop delivery to affected sockets when a block/unfriend/match-end takes effect.
--   A membership FK alone does NOT grant permission or prove active participation.
--
-- Message history and live delivery:
--   Persist an authorized send before any live delivery, even with no other
--     clients connected or subscribed. Closing the window does not clear history.
--   On open or reopen, load the authorized stored history in (created_at, id)
--     order, including messages sent before the window opened or while offline.
--     This applies to private chats and to match chats while the match is active;
--     the read rules above still apply to history.
--
-- Match finalization:
--   Lock game_match FOR UPDATE. If already ended, verify/reuse the saved result;
--     never apply statistics twice. Only the authoritative server supplies results.
--   Insert match_user rows for the roster; set rounds, winner_user_id, ended_at;
--     delete all messages for the match's chat; commit as one transaction.
--   Historical is_winner is derived as (game_match.winner_user_id = match_user.user_id).
--   Keep the empty chat and membership rows with the completed match for history.
--
-- Abandonment / recovery:
--   Lock the unfinished match; DELETE its chat row (chat.id = game_match.chat_id) to
--     cascade into game_match, match_user, chat_user and message. Deleting game_match
--     alone is rejected at commit because it would leave an ownerless chat.
--     Never delete a completed match here.
--   After a server crash, remove matches known to belong to the interrupted runtime.
--     Do not treat every unfinished match as stale if another runtime can own it.
--     Decide reconnect/forfeit timeouts in the game rules, not from socket loss alone.
--
-- Other deliberate limits:
--   Reject whitespace-only messages in the backend too; the 150-character limit is
--     retained from the original draft and can be changed when the UX is agreed.
--   Credential existence, email verification, OAuth linking, retention, and session
--     cookie/CSRF behavior belong to the authentication module, not just this DDL.
--   The two original log tables held UI strings, not event history. They are omitted
--     until needed; fixed display strings can live in versioned localization files.

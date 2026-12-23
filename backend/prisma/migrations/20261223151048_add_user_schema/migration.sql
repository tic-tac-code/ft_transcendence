BEGIN;

-- CreateTable
CREATE TABLE "profile_pic" (
    "id" SERIAL NOT NULL,
    "path" TEXT NOT NULL,
    "uploaded_by" UUID,

    CONSTRAINT "profile_pic_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "profile_pic_path_check" CHECK (btrim("path") <> '')
);

-- CreateTable
CREATE TABLE "theme" (
    "id" SERIAL NOT NULL,
    "key" TEXT NOT NULL,
    "is_default" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "theme_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "theme_key_check" CHECK (btrim("key") <> '')
);

CREATE UNIQUE INDEX "theme_one_default_idx" ON "theme"("is_default") WHERE "is_default";

-- Only library pictures are eligible as defaults, never another user's upload.
CREATE FUNCTION random_profile_pic_id() RETURNS integer
LANGUAGE sql VOLATILE
SET search_path = pg_catalog, public
AS $$
    SELECT id FROM public.profile_pic WHERE uploaded_by IS NULL ORDER BY random() LIMIT 1;
$$;

CREATE FUNCTION default_theme_id() RETURNS integer
LANGUAGE sql STABLE
SET search_path = pg_catalog, public
AS $$
    SELECT id FROM public.theme WHERE is_default;
$$;

-- CreateTable
CREATE TABLE "app_user" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "username" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "profile_pic_id" INTEGER NOT NULL DEFAULT random_profile_pic_id(),
    "theme_id" INTEGER NOT NULL DEFAULT default_theme_id(),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "app_user_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "app_user_username_check" CHECK ("username" = btrim("username") AND "username" <> ''),
    CONSTRAINT "app_user_email_check" CHECK ("email" = btrim("email") AND "email" <> '')
);

CREATE UNIQUE INDEX "app_user_username_ci_key" ON "app_user"(lower("username"));
CREATE UNIQUE INDEX "app_user_email_ci_key" ON "app_user"(lower("email"));

-- CreateIndex
CREATE INDEX "app_user_profile_pic_id_idx" ON "app_user"("profile_pic_id");

-- CreateIndex
CREATE INDEX "app_user_theme_id_idx" ON "app_user"("theme_id");

-- CreateIndex
CREATE UNIQUE INDEX "profile_pic_path_key" ON "profile_pic"("path");

-- CreateIndex
CREATE INDEX "profile_pic_uploaded_by_idx" ON "profile_pic"("uploaded_by");

-- CreateIndex
CREATE UNIQUE INDEX "theme_key_key" ON "theme"("key");

-- AddForeignKey
ALTER TABLE "app_user" ADD CONSTRAINT "app_user_profile_pic_id_fkey" FOREIGN KEY ("profile_pic_id") REFERENCES "profile_pic"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "app_user" ADD CONSTRAINT "app_user_theme_id_fkey" FOREIGN KEY ("theme_id") REFERENCES "theme"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "profile_pic" ADD CONSTRAINT "profile_pic_uploaded_by_fkey" FOREIGN KEY ("uploaded_by") REFERENCES "app_user"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

INSERT INTO "profile_pic" ("path") VALUES ('/avatars/default.svg');
INSERT INTO "theme" ("key", "is_default") VALUES ('basic', true);

COMMIT;

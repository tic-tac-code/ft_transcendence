BEGIN;

-- Do not silently turn any uploaded pictures into library entries.
LOCK TABLE public."profile_pic" IN ACCESS EXCLUSIVE MODE;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM public."profile_pic" WHERE "uploaded_by" IS NOT NULL) THEN
        RAISE EXCEPTION 'Cannot remove uploader metadata while uploaded profile pictures exist'
            USING HINT = 'Move affected users to library pictures and remove the uploaded rows before retrying.';
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.random_profile_pic_id() RETURNS integer
LANGUAGE sql VOLATILE
SET search_path = pg_catalog, public
AS $$
    SELECT id FROM public.profile_pic ORDER BY random() LIMIT 1;
$$;

-- DropForeignKey
ALTER TABLE public."profile_pic" DROP CONSTRAINT "profile_pic_uploaded_by_fkey";

-- DropIndex
DROP INDEX public."profile_pic_uploaded_by_idx";

-- AlterTable
ALTER TABLE public."profile_pic" DROP COLUMN "uploaded_by";

COMMIT;

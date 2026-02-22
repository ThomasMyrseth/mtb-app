-- Drop constraints
ALTER TABLE "public"."comments" DROP CONSTRAINT "comments_user_id_fkey";
ALTER TABLE "public"."follows" DROP CONSTRAINT "follows_follows_user_fkey";
ALTER TABLE "public"."follows" DROP CONSTRAINT "follows_user_being_followed_fkey";
ALTER TABLE "public"."likes" DROP CONSTRAINT "likes_liked_by_fkey";
ALTER TABLE "public"."ride" DROP CONSTRAINT "ride_user_id_fkey";
ALTER TABLE "public"."trails" DROP CONSTRAINT "trails_created_by_fkey";

-- Change columns to uuid using USING cast
ALTER TABLE "public"."users" ALTER COLUMN "id" TYPE uuid USING "id"::uuid;
ALTER TABLE "public"."comments" ALTER COLUMN "user_id" TYPE uuid USING "user_id"::uuid;
ALTER TABLE "public"."follows" ALTER COLUMN "user_being_followed" TYPE uuid USING "user_being_followed"::uuid;
ALTER TABLE "public"."follows" ALTER COLUMN "follows_user" TYPE uuid USING "follows_user"::uuid;
ALTER TABLE "public"."likes" ALTER COLUMN "liked_by" TYPE uuid USING "liked_by"::uuid;
ALTER TABLE "public"."ride" ALTER COLUMN "user_id" TYPE uuid USING "user_id"::uuid;
ALTER TABLE "public"."trails" ALTER COLUMN "created_by" TYPE uuid USING "created_by"::uuid;

-- Recreate constraints
ALTER TABLE "public"."comments"
    ADD CONSTRAINT "comments_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id");
ALTER TABLE "public"."follows"
    ADD CONSTRAINT "follows_follows_user_fkey" FOREIGN KEY ("follows_user") REFERENCES "public"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE "public"."follows"
    ADD CONSTRAINT "follows_user_being_followed_fkey" FOREIGN KEY ("user_being_followed") REFERENCES "public"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE "public"."likes"
    ADD CONSTRAINT "likes_liked_by_fkey" FOREIGN KEY ("liked_by") REFERENCES "public"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE "public"."ride"
    ADD CONSTRAINT "ride_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE "public"."trails"
    ADD CONSTRAINT "trails_created_by_fkey" FOREIGN KEY ("created_by") REFERENCES "public"."users"("id");

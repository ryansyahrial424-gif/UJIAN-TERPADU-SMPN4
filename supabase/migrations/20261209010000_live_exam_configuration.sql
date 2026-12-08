-- Additive live exam configuration synchronization. Existing exam records remain unchanged.
alter table public.smpn4_exam_runtime_sessions
 add column if not exists config_version integer not null default 1,
 add column if not exists question_settings_updated_at timestamptz;

create or replace function public.smpn4_sync_exam_session_questions(
 p_session_id uuid,p_student_id text,p_expected_revision integer,
 p_question_snapshot jsonb,p_answers_pg jsonb,p_answers_essay jsonb,
 p_question_settings_updated_at timestamptz
) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_session public.smpn4_exam_runtime_sessions%rowtype;
 v_progress public.smpn4_exam_answer_progress%rowtype;
 v_has_progress boolean:=false; v_revision integer:=0;
begin
 if p_session_id is null or coalesce(p_student_id,'')='' or p_expected_revision is null or p_expected_revision<0
 or jsonb_typeof(p_question_snapshot)<>'array' or jsonb_typeof(p_answers_pg)<>'array'
 or jsonb_typeof(p_answers_essay)<>'array' or jsonb_array_length(p_question_snapshot)=0
 or jsonb_array_length(p_question_snapshot)<>jsonb_array_length(p_answers_pg)
 or jsonb_array_length(p_question_snapshot)<>jsonb_array_length(p_answers_essay) then
 return jsonb_build_object('changed',false,'outcome','invalid_input'); end if;
 select * into v_session from public.smpn4_exam_runtime_sessions
 where session_id=p_session_id and student_id=p_student_id for update;
 if not found or v_session.status<>'active' or v_session.expires_at<=now() or coalesce(v_session.violations,0)>=3 then
 return jsonb_build_object('changed',false,'outcome','inactive_session'); end if;
 select * into v_progress from public.smpn4_exam_answer_progress
 where session_id=p_session_id and student_id=p_student_id for update;
 v_has_progress:=found;
 if v_has_progress then v_revision:=coalesce(v_progress.revision,0); end if;
 if v_revision<>p_expected_revision then
 return jsonb_build_object('changed',false,'outcome','revision_conflict','revision',v_revision); end if;
 update public.smpn4_exam_runtime_sessions set question_snapshot=p_question_snapshot,
 config_version=coalesce(config_version,1)+1,question_settings_updated_at=p_question_settings_updated_at
 where session_id=p_session_id and student_id=p_student_id;
 if v_has_progress then
 update public.smpn4_exam_answer_progress set answers_pg=p_answers_pg,answers_essay=p_answers_essay,
 revision=v_revision+1,updated_at=now() where session_id=p_session_id and student_id=p_student_id;
 v_revision:=v_revision+1; end if;
 return jsonb_build_object('changed',true,'outcome','updated','revision',v_revision,'config_version',coalesce(v_session.config_version,1)+1);
end; $$;
revoke all on function public.smpn4_sync_exam_session_questions(uuid,text,integer,jsonb,jsonb,jsonb,timestamptz) from public;
grant execute on function public.smpn4_sync_exam_session_questions(uuid,text,integer,jsonb,jsonb,jsonb,timestamptz) to service_role;

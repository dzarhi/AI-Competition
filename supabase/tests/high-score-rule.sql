-- Run after installing the high-score index and RPCs. Test votes are rolled back.
do $$
declare
  presenter_ids text[];
  presenter_name text;
  test_name text;
  test_score integer;
  violation_name text;
begin
  select array_agg(id order by sort_order) into presenter_ids
  from (select id, sort_order from public.presenters where active order by sort_order limit 2) as selected;
  if coalesce(cardinality(presenter_ids), 0) < 2 then
    raise exception 'At least two active presenters are required for this test.';
  end if;
  select name into presenter_name from public.presenters where id = presenter_ids[2];

  begin
    for test_score in 8..10 loop
      test_name := 'high-score-test-' || gen_random_uuid()::text;
      perform public.submit_vote(test_name, 'audience', null, presenter_ids[1], test_score);

      if not exists (select 1 from public.get_used_high_scores(test_name) where score = test_score) then
        raise exception 'Used high score % was not returned.', test_score;
      end if;

      begin
        perform public.submit_vote(test_name, 'audience', null, presenter_ids[2], test_score);
        raise exception 'Duplicate high score % was accepted.', test_score;
      exception when unique_violation then
        if sqlerrm <> 'This high score has already been used by this voter.' then
          raise;
        end if;
      end;

      begin
        insert into public.votes (voter_name, voter_role, presenter_id, presenter_name, score)
        values ('  ' || upper(test_name) || '  ', 'judge', presenter_ids[2], presenter_name, test_score);
        raise exception 'High score % was reused across roles.', test_score;
      exception when unique_violation then
        get stacked diagnostics violation_name = constraint_name;
        if violation_name <> 'votes_one_high_score_per_voter' then
          raise;
        end if;
      end;
    end loop;

    for test_score in 1..7 loop
      test_name := 'low-score-test-' || gen_random_uuid()::text;
      perform public.submit_vote(test_name, 'audience', null, presenter_ids[1], test_score);
      perform public.submit_vote(test_name, 'audience', null, presenter_ids[2], test_score);
      begin
        perform public.submit_vote(test_name, 'audience', null, presenter_ids[1], test_score);
        raise exception 'Duplicate vote for the same presenter was accepted.';
      exception when unique_violation then
        if sqlerrm <> 'A vote for this presenter and voter already exists.' then
          raise;
        end if;
      end;
    end loop;

    raise exception using errcode = 'P0002', message = 'roll back test votes';
  exception when sqlstate 'P0002' then
    if sqlerrm <> 'roll back test votes' then
      raise;
    end if;
  end;
end;
$$;

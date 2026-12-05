-- The manager-role assignment function is a trigger helper, not a public RPC.
revoke all on function public.haven_home_assign_manager_role() from public, anon, authenticated;

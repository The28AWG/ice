import 'package:ice/src/agent/agent_state_copy.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_state_access.dart';
import 'package:ice/src/agent/ice_session_state_machine.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/check_scheduler.dart';

/// Синхронизирует agent state после изменения checklist (§6.1.3).
IceAgentState onAgentChecklistStateChanged({
  required IceAgentState state,
  required ChecklistSet checklistSet,
}) =>
    copyAgentState(
      state,
      AgentStateCopy(
        lists: AgentListsCopy(
          checklistSet: checklistSet,
          schedulerState: CheckSchedulerState(
            set: checklistSet,
            triggeredQueues: state.triggeredQueues,
            checklistIndex: state.schedulerState.checklistIndex,
            initialCheckPerformed: state.schedulerState.initialCheckPerformed,
          ),
        ),
        session: AgentSessionCopy(
          sessionState: computeIceSessionState(checklistSet),
        ),
      ),
    );

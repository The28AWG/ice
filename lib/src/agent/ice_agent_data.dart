import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_state_access.dart';
import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/transport/data_sender.dart';

/// Разрешает путь отправки данных для stream/component (§12.1).
DataSendPath? resolveAgentDataSendPath({
  required IceAgentState state,
  required String streamId,
  required int componentId,
  Set<String> iceOptions = const {},
}) {
  final checklist = _checklistForStream(state, streamId);
  if (checklist == null) {
    return null;
  }

  final validList = state.validListSet.validListFor(streamId);
  var componentIds = validList.componentIds();
  if (componentIds.isEmpty) {
    componentIds = {componentId};
  }

  return resolveSendPath(
    DataSendContext(
      componentId: componentId,
      validList: validList,
      checklistState: checklist.state,
      implementation: state.localImplementation,
      localRole: state.localRole,
      iceOptions: iceOptions,
      streamComponentIds: componentIds,
      previousSelected: state.preservedSelectedPairs[streamId]?[componentId],
    ),
  );
}

Checklist? _checklistForStream(IceAgentState state, String streamId) {
  for (final checklist in state.checklistSet.checklists) {
    if (checklist.streamId == streamId) {
      return checklist;
    }
  }
  return null;
}

import 'package:ice/src/agent/lite_agent_bootstrap.dart';
import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/transport/data_sender.dart';
import 'package:ice/src/types/ice_implementation.dart';

/// Разрешает путь отправки данных для lite-сессии (§12.1.1).
DataSendPath? resolveLiteDataSendPath({
  required LiteAgentSession session,
  required String streamId,
  required int componentId,
}) {
  final checklist = _checklistForStream(session, streamId);
  if (checklist == null) {
    return null;
  }

  final validList = session.validListSet.validListFor(streamId);
  var componentIds = validList.componentIds();
  if (componentIds.isEmpty) {
    componentIds = {componentId};
  }

  return resolveSendPath(
    DataSendContext(
      componentId: componentId,
      validList: validList,
      checklistState: checklist.state,
      implementation: IceImplementation.lite,
      localRole: session.agentState.role,
      iceOptions: const {},
      streamComponentIds: componentIds,
    ),
  );
}

Checklist? _checklistForStream(LiteAgentSession session, String streamId) {
  for (final checklist in session.checklistSet.checklists) {
    if (checklist.streamId == streamId) {
      return checklist;
    }
  }
  return null;
}

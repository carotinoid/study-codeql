/**
 * @name Complete Data Flow Graph for Command Execution
 * @description Generates a complete data flow graph for the user-input-to-os-system scenario.
 * @kind graph
 * @id python/example/user-input-to-os-system-graph
 */

import python
import semmle.python.ApiGraphs
import semmle.python.dataflow.new.DataFlow
import semmle.python.dataflow.new.TaintTracking

// 1) ConfigSig 구현 (DataFlow 설정) - 기존과 동일
module MyConfig implements DataFlow::ConfigSig {
  predicate isSource(DataFlow::Node source) {
    source = API::builtin("input").getACall().getReturn().asSource()
  }

  predicate isSink(DataFlow::Node sink) {
    sink = API::moduleImport("os").getMember("system").getACall().getParameter(0).asSink()
  }
}

// 2) TaintTracking 인스턴스 생성 - 기존과 동일
module Flow = TaintTracking::Global<MyConfig>;

// 'import Flow::PathGraph'는 더 이상 필요하지 않습니다.
// @kind graph 쿼리는 select 절이 직접 그래프를 정의하며,
// 별도의 'edges' 결과 집합을 생성할 필요가 없기 때문입니다.

from Flow::PathNode source, Flow::PathNode target
// 'edges' predicate를 직접 호출하는 대신,
// 한 노드에서 다음 노드로의 직접적인 흐름을 나타내는 'getASuccessor()'를 사용합니다.
where target = source.getASuccessor()
select source, target
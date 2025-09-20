/**
 * @name User-provided data to command execution
 * @description Find flows from input() -> os.system(...)
 * @kind path-problem
 * @problem.severity error
 * @id python/example/user-input-to-os-system
 */

import python
import semmle.python.ApiGraphs
import semmle.python.dataflow.new.DataFlow
import semmle.python.dataflow.new.TaintTracking

// 1) ConfigSig 구현 (DataFlow 설정)
module MyConfig implements DataFlow::ConfigSig {
  // source: input() 호출의 반환값을 dataflow 노드로 가져옴
  predicate isSource(DataFlow::Node source) {
    source = API::builtin("input").getACall().getReturn().asSource()
  }

  // sink: os.system(...) 의 첫 번째 인자 (position 0)을 dataflow 노드로 가져옴
  predicate isSink(DataFlow::Node sink) {
    sink = API::moduleImport("os").getMember("system").getACall().getParameter(0).asSink()
  }
}

// 2) TaintTracking 인스턴스 생성
module Flow = TaintTracking::Global<MyConfig>;

// 3) PathGraph는 Flow 모듈에서 import (중요!)
import Flow::PathGraph

from Flow::PathNode source, Flow::PathNode sink
where Flow::flowPath(source, sink)
select sink.getNode(), source, sink, "User input flows to a command executed by os.system."

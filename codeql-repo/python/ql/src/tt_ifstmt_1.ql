/**
 * @name User input -> os.system with gating if conditions (Python)
 * @description Find flows from input() -> os.system(...) and show the enclosing `if` condition (if any).
 * @kind path-problem
 * @problem.severity error
 * @id python/example/user-input-to-os-system-with-conditions-fixed
 */

import python
import semmle.python.ApiGraphs
import semmle.python.dataflow.new.DataFlow
import semmle.python.dataflow.new.TaintTracking

module MyConfig implements DataFlow::ConfigSig {
  predicate isSource(DataFlow::Node source) {
    source = API::builtin("input").getACall().getReturn().asSource()
  }

  predicate isSink(DataFlow::Node sink) {
    sink = API::moduleImport("os").getMember("system").getACall().getParameter(0).asSink()
  }
}

module Flow = DataFlow::Global<MyConfig>;
import Flow::PathGraph

/** 주어진 PathNode가 속한(포함된) if문의 조건 문자열을 얻는다(없으면 빈 문자열) */
string getConditionString(Flow::PathNode pnode) {
  exists(Expr e, If ifStmt |
    // pnode가 표현식 노드로 변환 가능한지 확인
    e = pnode.getNode().asExpr() and
    // ifStmt의 본문 또는 orelse에 이 표현식이 포함되어 있는지 확인
    ( ifStmt.getBody().contains(e) or ifStmt.getOrelse().contains(e) ) and
    result = "Passes condition: " + ifStmt.getTest().toString()
  )
}

/** 경로 쿼리: source->sink 경로와 함께 조건문 텍스트를 출력 */
from Flow::PathNode source, Flow::PathNode sink, string cond
where Flow::flowPath(source, sink)
  and cond = getConditionString(sink) // sink에 해당하는 경로 노드에 대한 조건문 추출
select sink.getNode(), source, sink,
  "User input flows to os.system(). " + cond
